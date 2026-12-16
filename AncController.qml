import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import "Store.js" as Store

// Headset state and commands for one view (a bar icon or the audio panel
// section). All instances share Store.js; only the leader runs the bundled
// arctis-anc helper.
Item {
  id: root
  visible: false

  // Synced from Store.js.
  property bool leader: false
  property bool present: false
  property bool headsetOn: false
  property bool needsSetup: false
  property string mode: "off"     // off | transparency | anc
  property int level: 5           // transparency strength 1..10
  property int battery: -1

  readonly property string tool: decodeURIComponent(Qt.resolvedUrl("arctis-anc").toString().replace(/^file:\/\//, ""))

  // Like omarchy.mv7plus: follow USB hotplug through PipeWire's node graph,
  // so nothing runs while the base station is unplugged. The base station's
  // node stays while the headset itself is off, so that still needs polling.
  readonly property var pwNodes: Pipewire.nodes ? Pipewire.nodes.values : []
  readonly property bool baseConnected: {
    for (var i = 0; i < pwNodes.length; i++) {
      var n = pwNodes[i]
      if (n && n.name && String(n.name).indexOf("Arctis_Nova_Pro_Wireless") >= 0) return true
    }
    return false
  }
  onBaseConnectedChanged: if (!baseConnected) Store.markAbsent()

  function execCli(args) {
    proc.done = false
    proc.command = ["python3", root.tool].concat(args)
    proc.running = true
  }

  function refresh() { Store.enqueue(["status"]) }
  function setMode(m) {
    if (["off", "transparency", "anc"].indexOf(m) < 0) return
    Store.setOptimistic("mode", m)
    Store.enqueue(["set", m])
  }
  function setLevel(l) {
    l = Math.max(1, Math.min(10, Math.round(l)))
    Store.setOptimistic("level", l)
    Store.enqueue(["level", String(l)])
  }
  function cycle() { Store.enqueue(["cycle"]) }

  Component.onCompleted: Store.register(root)
  Component.onDestruction: Store.unregister(root)

  Process {
    id: proc
    property bool done: true
    stdout: StdioCollector {
      onStreamFinished: if (!proc.done) { proc.done = true; Store.finish(this.text) }
    }
    // A helper that dies without output must not leave the queue stuck.
    onExited: Qt.callLater(function() { if (!proc.done) { proc.done = true; Store.finish("") } })
  }

  // Polls: catches the headset powering on/off and the ANC button on the cup.
  Timer {
    interval: 3000
    running: root.leader && root.baseConnected
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }
}
