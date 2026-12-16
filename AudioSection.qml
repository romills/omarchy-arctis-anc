import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Section for the audio panel's "audio-device" extension point (prototype).
// The host loads this below Output while the Arctis is the default sink and
// sets `bar` and `sink`. `available` tells the host whether to show it.
Column {
  id: root

  property QtObject bar: null
  property var sink: null
  readonly property bool available: anc.headsetOn

  spacing: Style.space(6)

  readonly property color fg: bar ? bar.foreground : Commons.Color.foreground
  readonly property string font: bar ? bar.fontFamily : Style.font.family

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  AncController { id: anc }

  Item {
    width: parent.width
    implicitHeight: Math.max(header.implicitHeight, batteryText.implicitHeight)

    PanelSectionHeader {
      id: header
      text: strings.t("section.title")
      foreground: root.fg
      fontFamily: root.font
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
    }

    Text {
      id: batteryText
      visible: anc.battery >= 0
      textFormat: Text.PlainText
      text: strings.t("battery").arg(Commons.I18n.formatNumber(anc.battery))
      color: Qt.darker(root.fg, 1.4)
      font.family: root.font
      font.pixelSize: Style.font.caption
      font.bold: true
      anchors.right: parent.right
      anchors.rightMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  ButtonGroup {
    x: Style.space(6)
    value: anc.mode
    foreground: root.fg
    fontFamily: root.font
    focusable: false
    options: [
      { value: "anc", label: strings.t("mode.anc"), icon: "\u{F02CB}" },
      { value: "transparency", label: strings.t("mode.transparency"), icon: "\u{F07C5}" },
      { value: "off", label: strings.t("mode.off"), icon: "\u{F07CE}" }
    ]
    onChanged: function(v) { anc.setMode(v) }
  }

  Item {
    width: parent.width
    implicitHeight: levelLabel.implicitHeight
    visible: anc.mode === "transparency"

    Text {
      id: levelLabel
      textFormat: Text.PlainText
      text: strings.t("level")
      color: Qt.darker(root.fg, 1.4)
      font.family: root.font
      font.pixelSize: Style.font.caption
      font.bold: true
      anchors.left: parent.left
      anchors.leftMargin: Style.space(6)
    }

    Text {
      textFormat: Text.PlainText
      text: Commons.I18n.formatNumber(Math.round(slider.liveValue)) + "/10"
      color: Qt.darker(root.fg, 1.4)
      font.family: root.font
      font.pixelSize: Style.font.caption
      font.bold: true
      anchors.right: parent.right
      anchors.rightMargin: Style.space(6)
    }
  }

  PanelSlider {
    id: slider
    visible: anc.mode === "transparency"
    x: Style.space(6)
    width: parent.width - Style.space(12)
    bar: root.bar
    minimum: 1
    maximum: 10
    step: 1
    integer: true
    tickCount: 10
    value: anc.level
    onReleased: function(v) { anc.setLevel(v) }
  }
}
