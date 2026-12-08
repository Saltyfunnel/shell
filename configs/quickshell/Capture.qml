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

  // Recording: starts a moment later. wf-recorder is exec'd (it replaces the shell), so the
  // SIGINT below reaches the recorder itself and the .mp4 closes properly. (Signalling the
  // shell instead left wf-recorder running in the background with no way to stop it.)
  property string recFile: ""
  property bool stopping: false

  function toggleRecord() {
    if (rec.running) {
      if (stopping) return
      stopping = true
      rec.signal(2)              // SIGINT: finish the file and exit
      stopGuard.restart()        // if it has not exited in 5s, ask harder
    } else if (!recDelay.running) {
      recDelay.restart()
    }
  }

  Timer {
    id: recDelay
    interval: 380
    onTriggered: {
      root.elapsed = 0
      root.stopping = false
      root.recFile = Quickshell.env("HOME") + "/Videos/Recordings/Recording-"
                     + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4"
      rec.running = true
    }
  }
  Timer { id: stopGuard; interval: 5000; onTriggered: if (rec.running) rec.signal(15) }
  Timer { running: rec.running; interval: 1000; repeat: true; onTriggered: root.elapsed++ }

  Process {
    id: rec
    // $1 = output file. 60 fps and a fast x264 preset keep a 2560x1440 recording light on the CPU.
    command: ["sh", "-c", [
      'mkdir -p "$(dirname "$1")"',
      'set -- -f "$1" -r 60 -p preset=veryfast',
      'if command -v pactl >/dev/null 2>&1; then s=$(pactl get-default-sink 2>/dev/null); [ -n "$s" ] && set -- "$@" "--audio=$s.monitor"; fi',
      'exec wf-recorder "$@"'
    ].join("\n"), "sh", root.recFile]
    onExited: (code) => {
      root.stopping = false
      stopGuard.stop()
      Quickshell.execDetached(["notify-send",
        code === 0 ? "Recording saved" : "Recording stopped (exit " + code + ")", root.recFile])
    }
  }

  IpcHandler {
    target: "capture"
    function area(): void { root.shot("area") }
    function screen(): void { root.shot("screen") }
    function record(): void { root.toggleRecord() }
  }
}
