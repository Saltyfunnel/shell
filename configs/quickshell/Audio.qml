// Audio.qml — default speaker and microphone (PipeWire), shared by the bar and the drawer.
pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
  id: root

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  PwObjectTracker { objects: [root.sink, root.source].filter(o => o) }

  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property real micVolume: source?.audio?.volume ?? 0
  readonly property bool micMuted: source?.audio?.muted ?? true

  function setVolume(v) {
    if (!sink?.audio) return
    sink.audio.muted = false
    sink.audio.volume = Math.max(0, Math.min(1, v))
  }
  function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted }
  function setMic(v) {
    if (!source?.audio) return
    source.audio.muted = false
    source.audio.volume = Math.max(0, Math.min(1, v))
  }
  function toggleMic() { if (source?.audio) source.audio.muted = !source.audio.muted }

  readonly property string volIcon: muted || volume <= 0.001 ? "󰝟"
                                  : volume < 0.34 ? "󰕿"
                                  : volume < 0.67 ? "󰖀" : "󰕾"
}
