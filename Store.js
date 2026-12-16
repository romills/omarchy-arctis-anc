.pragma library

// Shared headset state and command queue across every AncController (one bar
// icon per monitor, plus the audio panel section), modelled on Omarchy's
// omarchy.mv7plus Store.js: one leader runs the helper, everyone else gets
// the same state, so displays never disagree and the device is polled once.

var listeners = []
var leader = null
var pending = []
var running = false

var state = {
  present: false,
  headsetOn: false,
  needsSetup: false,
  mode: "off",
  level: 5,
  battery: -1
}

var MODES = ["off", "transparency", "anc"]

function sync(c) {
  for (var k in state) c[k] = state[k]
}

function broadcast() {
  for (var i = 0; i < listeners.length; i++) sync(listeners[i])
}

function electLeader() {
  leader = listeners.length ? listeners[0] : null
  for (var i = 0; i < listeners.length; i++) listeners[i].leader = (listeners[i] === leader)
}

function register(c) {
  if (listeners.indexOf(c) === -1) listeners.push(c)
  if (!leader) electLeader()
  else c.leader = false
  sync(c)
}

function unregister(c) {
  listeners = listeners.filter(function(x) { return x !== c })
  if (leader === c) {
    var wasRunning = running
    running = false
    electLeader()
    if (wasRunning) drain()
  }
}

// Commands of the same kind replace each other, so dragging a slider sends
// only the last value.
function kind(args) { return args[0] === "cycle" ? "set" : args[0] }

function enqueue(args) {
  var k = kind(args)
  pending = pending.filter(function(a) { return kind(a) !== k })
  pending.push(args)
  drain()
}

function drain() {
  if (running || !leader || pending.length === 0) return
  running = true
  leader.execCli(pending.shift())
}

function setOptimistic(key, value) {
  state[key] = value
  broadcast()
}

function apply(text) {
  var s
  try { s = JSON.parse(text) } catch (e) { return }
  if (!s || typeof s !== "object") return
  state.present = s.present === true
  state.headsetOn = s.on === true
  state.needsSetup = state.present && s.error === "permission"
  if (MODES.indexOf(s.mode) >= 0) state.mode = s.mode
  if (typeof s.level === "number" && s.level >= 1 && s.level <= 10) state.level = Math.round(s.level)
  state.battery = typeof s.battery === "number" ? Math.round(s.battery) : -1
}

function finish(text) {
  apply(text)
  running = false
  broadcast()
  drain()
}

function markAbsent() {
  pending = []
  state.present = false
  state.headsetOn = false
  state.needsSetup = false
  broadcast()
}
