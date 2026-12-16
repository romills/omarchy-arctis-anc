import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Noise cancelling for the SteelSeries Arctis Nova Pro Wireless. Shown only
// while the headset is powered on (or when the base station is plugged in but
// not yet accessible, to point at the setup step). Talks to the base station
// through the bundled arctis-anc helper, which prints the state as JSON.
BarWidget {
  id: root
  moduleName: "io.github.romills.arctis-anc"

  readonly property string tool: decodeURIComponent(Qt.resolvedUrl("arctis-anc").toString().replace(/^file:\/\//, ""))

  property bool headsetOn: false
  property bool needsSetup: false
  property string mode: "off"     // off | transparency | anc
  property int level: 5           // transparency strength 1..10
  property int battery: -1
  property bool popupOpen: false
  property var pending: null      // a command queued while another runs

  function close() { popupOpen = false }

  function apply(text) {
    var s
    try { s = JSON.parse(text) } catch (e) { return }
    if (!s || typeof s !== "object") return
    headsetOn = s.on === true
    needsSetup = s.present === true && s.error === "permission"
    if (["off", "transparency", "anc"].indexOf(s.mode) >= 0) mode = s.mode
    if (typeof s.level === "number" && s.level >= 1 && s.level <= 10) level = Math.round(s.level)
    battery = typeof s.battery === "number" ? Math.round(s.battery) : -1
    if (!headsetOn) popupOpen = false
  }

  function exec(args) {
    if (proc.running) { pending = args; return }
    proc.command = ["python3", root.tool].concat(args)
    proc.running = true
  }

  function refresh() { if (!proc.running) exec(["status"]) }
  function setMode(m) { mode = m; exec(["set", m]) }
  function setLevel(l) { l = Math.max(1, Math.min(10, Math.round(l))); level = l; exec(["level", String(l)]) }
  function cycle() { exec(["cycle"]) }

  Process {
    id: proc
    stdout: StdioCollector { onStreamFinished: root.apply(this.text) }
    onExited: {
      if (root.pending) {
        var next = root.pending
        root.pending = null
        Qt.callLater(function() { root.exec(next) })
      }
    }
  }

  // The base station has no push channel we can listen to cheaply from QML,
  // so poll: catches the headset powering on/off and the ANC button on the cup.
  Timer {
    interval: 4000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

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
      if (b === Qt.RightButton) root.cycle()
      else root.popupOpen = !root.popupOpen
    }
    onWheelMoved: function(delta) {
      if (!root.needsSetup && root.mode === "transparency") root.setLevel(root.level + (delta > 0 ? 1 : -1))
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
        onChanged: function(v) { root.setMode(v) }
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
        onReleased: function(v) { root.setLevel(v) }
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
