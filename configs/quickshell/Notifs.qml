// Notifs.qml — the notification server. Replaces mako: toasts pop up under the bar (Toasts.qml)
// and everything is kept in `history`, which the drawer lists.
// Do Not Disturb: critical notifications are still shown.
pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
  id: root

  property bool dnd: false
  property var history: []       // newest first: { id, app, summary, body, icon, time, urgent, ms }
  property var queue: []         // toasts waiting to be shown
  readonly property var current: queue.length > 0 ? queue[0] : null
  property bool paused: false    // pointer over the toast: stop the countdown

  readonly property string iconScheme: "image://icon/"

  // a real picture if the app sent one, else its theme icon, else ""
  function iconOf(n) {
    if (n.image && !n.image.startsWith(iconScheme)) return n.image
    const name = n.image ? n.image.substring(iconScheme.length) : (n.appIcon || n.desktopEntry || "")
    return name !== "" ? Quickshell.iconPath(name, true) : ""
  }

  function ago(ts) {
    const m = Math.floor((Date.now() - ts) / 60000)
    if (m < 1) return "now"
    if (m < 60) return m + "m"
    const h = Math.floor(m / 60)
    return h < 24 ? h + "h" : Math.floor(h / 24) + "d"
  }

  function push(n) {
    const urgent = n.urgency === NotificationUrgency.Critical
    const text = (n.summary || "") + (n.body || "")
    const item = {
      id: n.id,
      app: n.appName || "",
      summary: n.summary || "",
      body: n.body || "",
      icon: iconOf(n),
      time: Date.now(),
      urgent: urgent,
      ms: urgent ? 10000 : (n.expireTimeout > 0 ? n.expireTimeout * 1000 : Math.min(9000, 5000 + Math.max(0, text.length - 40) * 40))
    }
    history = [item].concat(history.filter(h => h.id !== item.id)).slice(0, 30)
    if (dnd && !urgent) return
    queue = queue.filter(q => q.id !== item.id).concat([item]).slice(-6)
  }

  function dismissToast() { queue = queue.slice(1) }
  function remove(id) { history = history.filter(h => h.id !== id); queue = queue.filter(q => q.id !== id) }
  function clearAll() { history = []; queue = [] }

  NotificationServer {
    keepOnReload: true
    bodySupported: true
    imageSupported: true
    actionsSupported: false
    onNotification: n => root.push(n)
  }

  // one countdown per toast; hovering the toast pauses it
  onCurrentChanged: { if (current) tick.restart(); else tick.stop() }
  onPausedChanged: { if (current) { if (paused) tick.stop(); else tick.restart() } }
  Timer {
    id: tick
    interval: root.current ? root.current.ms : 5000
    onTriggered: root.dismissToast()
  }

  IpcHandler {
    target: "notifs"
    function dnd(): void { root.dnd = !root.dnd }
    function clear(): void { root.clearAll() }
  }
}
