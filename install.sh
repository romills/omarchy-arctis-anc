#!/usr/bin/env bash
# Install Arctis ANC into Omarchy: grant access to the headset's base station,
# install the plugin, and put it on the bar.
#
#   ./install.sh               install (copies this checkout into your plugins)
#   ./install.sh --udev-only   only install the udev rule (after `omarchy plugin add`)
#   ./install.sh --uninstall   remove the plugin, its bar entry and the udev rule
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ID="io.github.romills.arctis-anc"
PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/${PLUGIN_ID}"
RULE_NAME="70-arctis-nova-pro-wireless.rules"
RULE_SRC="$ROOT/udev/$RULE_NAME"
RULE_DST="/etc/udev/rules.d/$RULE_NAME"
MODE=install

for arg in "$@"; do
  case "$arg" in
    --udev-only) MODE=udev ;;
    --uninstall) MODE=uninstall ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }

reload_udev() {
  sudo udevadm control --reload-rules
  sudo udevadm trigger --action=change --subsystem-match=hidraw
}

install_udev() {
  if [[ -f $RULE_DST ]] && cmp -s "$RULE_SRC" "$RULE_DST"; then
    log "udev rule already installed"
    return
  fi
  log "Installing udev rule $RULE_DST (needs sudo)"
  sudo install -m 0644 "$RULE_SRC" "$RULE_DST"
  reload_udev
}

case "$MODE" in
  udev)
    install_udev
    ;;
  uninstall)
    log "Disabling $PLUGIN_ID"
    omarchy plugin disable "$PLUGIN_ID" 2>/dev/null || true
    if [[ -d $PLUGIN_DIR ]]; then
      log "Removing $PLUGIN_DIR"
      rm -rf -- "$PLUGIN_DIR"
    fi
    if [[ -f $RULE_DST ]]; then
      log "Removing udev rule (needs sudo)"
      sudo rm -f -- "$RULE_DST"
      reload_udev
    fi
    ;;
  install)
    install_udev
    if [[ $ROOT != "$PLUGIN_DIR" ]]; then
      log "Copying plugin to $PLUGIN_DIR"
      mkdir -p "$PLUGIN_DIR"
      for f in manifest.json BarWidget.qml AncController.qml AudioSection.qml Store.js arctis-anc LICENSE README.md; do
        install -m "$([[ $f == arctis-anc ]] && echo 0755 || echo 0644)" "$ROOT/$f" "$PLUGIN_DIR/$f"
      done
      mkdir -p "$PLUGIN_DIR/i18n" "$PLUGIN_DIR/udev"
      install -m 0644 "$ROOT"/i18n/*.json "$PLUGIN_DIR/i18n/"
      install -m 0644 "$RULE_SRC" "$PLUGIN_DIR/udev/"
      install -m 0755 "$ROOT/install.sh" "$PLUGIN_DIR/install.sh"
    fi
    omarchy plugin validate "$PLUGIN_DIR"
    log "Enabling $PLUGIN_ID on the bar"
    # The shell rescans plugins after the copy; give it a moment if it is busy.
    for attempt in 1 2 3 4 5; do
      omarchy plugin enable "$PLUGIN_ID" --section right && break
      (( attempt == 5 )) && { echo "Could not enable; run: omarchy plugin enable $PLUGIN_ID --section right" >&2; exit 1; }
      sleep 2
    done
    log "Done. Status: $(python3 "$PLUGIN_DIR/arctis-anc" status)"
    ;;
esac
