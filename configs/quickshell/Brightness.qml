// Brightness.qml — screen backlight (laptops). `has` stays false on a desktop, so the slider hides.
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property bool has: false
  property real value: 0

  function refresh() { if (!rd.running) rd.running = true }
  function set(v) { value = Math.max(0.01, Math.min(1, v)); throttle.restart() }

  Process {
    id: rd
    command: ["brightnessctl", "-m", "-c", "backlight"]
    stdout: StdioCollector {
      onStreamFinished: {
        const p = text.trim().split(",")
        if (p.length >= 5) {
          root.value = parseInt(p[3]) / 100
          root.has = true
        }
      }
    }
  }
  // send changes at most every 60 ms while dragging
  Timer {
    id: throttle
    interval: 60
    onTriggered: Quickshell.execDetached(["brightnessctl", "-c", "backlight", "set", Math.round(root.value * 100) + "%"])
  }
  Component.onCompleted: refresh()
}
