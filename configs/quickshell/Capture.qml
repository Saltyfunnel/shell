// Capture.qml — screenshots (grim + slurp) and screen recording (wf-recorder).
// Files go to ~/Pictures/Screenshots and ~/Videos/Recordings. Needs: grim slurp wl-clipboard
// wf-recorder libnotify (all in your installer already).
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property bool recording: rec.running
  property int elapsed: 0
  readonly property string elapsedText: {
    const m = Math.floor(elapsed / 60), s = elapsed % 60
    return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
  }

  // Screenshot. Runs a moment later so the drawer has time to close and is not in the picture.
  property string pendingMode: "area"
  function shot(mode) { pendingMode = mode; shotDelay.restart() }
  Timer {
    id: shotDelay
    interval: 380
    onTriggered: Quickshell.execDetached(["sh", "-c", [
      'dir="$HOME/Pictures/Screenshots"; mkdir -p "$dir"',
      'f="$dir/screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"',
      'if [ "$1" = area ]; then g=$(slurp) || exit 0; grim -g "$g" "$f"; else grim "$f"; fi || exit 1',
      'wl-copy < "$f"',
      'notify-send -i "$f" "Screenshot saved" "$f"'
    ].join("\n"), "sh", root.pendingMode])
  }

  // Recording: starts a moment later, stop sends SIGINT so the .mp4 closes properly.
  function toggleRecord() {
    if (rec.running) rec.signal(2)
    else recDelay.restart()
  }
  Timer { id: recDelay; interval: 380; onTriggered: { root.elapsed = 0; rec.running = true } }
  Timer { running: rec.running; interval: 1000; repeat: true; onTriggered: root.elapsed++ }

  Process {
    id: rec
    command: ["sh", "-c", [
      'dir="$HOME/Videos/Recordings"; mkdir -p "$dir"',
      'f="$dir/Recording-$(date +%Y-%m-%d_%H-%M-%S).mp4"',
      'set -- -f "$f"',
      'if command -v pactl >/dev/null 2>&1; then s=$(pactl get-default-sink 2>/dev/null); [ -n "$s" ] && set -- "$@" "--audio=$s.monitor"; fi',
      'wf-recorder "$@"',
      'notify-send "Recording saved" "$f"'
    ].join("\n")]
  }

  IpcHandler {
    target: "capture"
    function area(): void { root.shot("area") }
    function screen(): void { root.shot("screen") }
    function record(): void { root.toggleRecord() }
  }
}
