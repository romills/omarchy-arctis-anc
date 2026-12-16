import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Noise cancelling for the SteelSeries Arctis Nova Pro Wireless. Shown only
// while the headset is powered on (or when the base station is plugged in but
// not yet accessible, to point at the setup step).
BarWidget {
  id: root
  moduleName: "io.github.romills.arctis-anc"

  property bool popupOpen: false
  function close() { popupOpen = false }

  // State and commands are shared with every other view (one icon per
  // monitor, the audio panel section) through Store.js.
  AncController { id: anc }

  readonly property bool headsetOn: anc.headsetOn
  readonly property bool needsSetup: anc.needsSetup
  readonly property string mode: anc.mode
  readonly property int level: anc.level
  readonly property int battery: anc.battery
  onHeadsetOnChanged: if (!headsetOn) popupOpen = false

  visible: headsetOn || needsSetup
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  readonly property string glyph: mode === "anc" ? "\u{F02CB}"            // md-headphones
                                : mode === "transparency" ? "\u{F07C5}"   // md-ear_hearing
                                : "\u{F07CE}"                             // md-headphones_off

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.glyph
    active: root.needsSetup
    tooltipText: root.needsSetup ? strings.t("tooltip.setup")
               : root.mode === "anc" ? strings.t("tooltip.anc")
               : root.mode === "transparency" ? strings.t("tooltip.transparency").arg(Commons.I18n.formatNumber(root.level))
               : strings.t("tooltip.off")
    onPressed: function(b) {
      if (root.needsSetup) return
      if (b === Qt.RightButton) anc.cycle()
      else root.popupOpen = !root.popupOpen
    }
    onWheelMoved: function(delta) {
      if (!root.needsSetup && root.mode === "transparency") anc.setLevel(root.level + (delta > 0 ? 1 : -1))
    }
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Row {
        width: parent.width
        Text {
          width: parent.width - batteryText.width
          textFormat: Text.PlainText
          text: strings.t("title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
        Text {
          id: batteryText
          visible: root.battery >= 0
          textFormat: Text.PlainText
          text: strings.t("battery").arg(Commons.I18n.formatNumber(root.battery))
          color: Commons.Color.popups.text
          opacity: 0.7
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      ButtonGroup {
        value: root.mode
        foreground: Commons.Color.popups.text
        options: [
          { value: "anc", label: strings.t("mode.anc") },
          { value: "transparency", label: strings.t("mode.transparency") },
          { value: "off", label: strings.t("mode.off") }
        ]
        onChanged: function(v) { anc.setMode(v) }
      }

      Text {
        textFormat: Text.PlainText
        text: strings.t("level") + "  " + Commons.I18n.formatNumber(slider.liveValue) + "/10"
        color: Commons.Color.popups.text
        opacity: root.mode === "transparency" ? 1 : 0.5
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      PanelSlider {
        id: slider
        width: parent.width
        bar: root.bar
        minimum: 1
        maximum: 10
        step: 1
        integer: true
        tickCount: 10
        value: root.level
        enabled: root.mode === "transparency"
        opacity: enabled ? 1 : 0.5
        onReleased: function(v) { anc.setLevel(v) }
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: strings.t("hint")
        color: Commons.Color.popups.text
        opacity: 0.6
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}
