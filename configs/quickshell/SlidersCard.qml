// SlidersCard.qml — speaker volume, microphone level and (laptops) screen brightness.
import QtQuick

Card {
  id: root

  padding: 12
  height: col.implicitHeight + 2 * padding
  Behavior on height { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

  Column {
    id: col
    width: parent.width
    spacing: 6

    HSlider {
      width: parent.width
      icon: Audio.volIcon
      value: Audio.volume
      dim: Audio.muted
      onMoved: v => Audio.setVolume(v)
      onIconClicked: Audio.toggleMute()
    }
    HSlider {
      width: parent.width
      icon: Audio.micMuted ? "󰍭" : "󰍬"
      value: Audio.micVolume
      dim: Audio.micMuted
      onMoved: v => Audio.setMic(v)
      onIconClicked: Audio.toggleMic()
    }
    HSlider {
      visible: Brightness.has
      width: parent.width
      icon: "󰃟"
      value: Brightness.value
      onMoved: v => Brightness.set(v)
    }
  }
}
