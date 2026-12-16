# Prototype: device sections in the Omarchy audio panel

This branch prototypes an **`audio-device` plugin kind** for Omarchy's audio
panel: a plugin declares which output devices it knows, and the audio panel
loads that plugin's section below *Output* while one of them is the default
sink. Arctis ANC is the first plugin to use it.

![Audio panel with the Arctis noise cancelling section](../docs/audio-panel-device-section.png)

## Plugin side

```json
{
  "kinds": ["bar-widget", "audio-device"],
  "entryPoints": { "barWidget": "BarWidget.qml", "audioDevice": "AudioSection.qml" },
  "audioDevice": { "nodeNames": ["alsa_output.usb-SteelSeries_Arctis_Nova_Pro_Wireless*"] }
}
```

The section (`AudioSection.qml`) is an Item that receives `bar` and `sink`
from the host and may expose `available: false` to hide itself (here: while
the headset is switched off even though its base station is connected).

## Host side

[`omarchy-audio-device-sections.patch`](omarchy-audio-device-sections.patch)
is the change to `shell/plugins/panels/audio/Panel.qml`, tried out as a clone
(`omarchy plugin clone omarchy.audio`). Because third-party widgets (a clone
included) get a facade bar API without the plugin registry, the prototype
finds plugins with `omarchy plugin list --json`; built into `omarchy.audio`
it would read `shell.pluginRegistry` directly.

## Trying it

```bash
omarchy plugin clone omarchy.audio            # creates <you>.audio and swaps it in
cd ~/.config/omarchy/plugins/<you>.audio
patch -p5 < ~/Work/omarchy-arctis-anc/prototype/omarchy-audio-device-sections.patch
omarchy restart shell
```

Undo with `omarchy plugin enable omarchy.audio` (restores the stock panel).
