// ToggleRow.qml — four quick toggles: network, Bluetooth, Do Not Disturb, microphone.
import Quickshell
import QtQuick

Item {
  id: root

  property string open: ""          // "", "net" or "bt"
  readonly property int rowH: 80

  height: rowH + (open !== "" ? Theme.gap + panel.height : 0)
  implicitHeight: height

  readonly property var btDevice: Connectivity.devices.find(d => d.connected) ?? null

  component Tile: Rectangle {
    id: t
    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool on: false
    property bool enabled: true
    signal clicked()
    signal rightClicked()

    width: (root.width - 3 * Theme.gap) / 4
    height: root.rowH
    radius: Theme.radiusMd
    color: on ? Colors.accent : (m.containsMouse ? Theme.tileHover : Theme.tile)
    border.width: 1
    border.color: on ? "transparent" : Theme.edgeSoft
    opacity: enabled ? 1 : 0.45
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Column {
      anchors.centerIn: parent
      width: parent.width - 12
      spacing: 2
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: t.icon
        color: t.on ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 22
      }
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: t.label
        color: t.on ? Theme.onAccent : Colors.text
        font.family: Theme.font
        font.pixelSize: 11
        font.bold: true
        elide: Text.ElideRight
      }
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: t.sub
        color: t.on ? Theme.alpha(Theme.onAccent, 0.75) : Colors.subtext
        font.family: Theme.font
        font.pixelSize: 9
        elide: Text.ElideRight
      }
    }
    MouseArea {
      id: m
      anchors.fill: parent
      hoverEnabled: true
      enabled: t.enabled
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: (mouse) => mouse.button === Qt.RightButton ? t.rightClicked() : t.clicked()
    }
  }

  Row {
    spacing: Theme.gap

    Tile {
      icon: !Connectivity.connected ? "󰖪" : (Connectivity.isWifi ? "󰖩" : "󰈀")
      label: Connectivity.isWifi || !Connectivity.connected ? "Wi-Fi" : "Network"
      sub: Connectivity.connected ? Connectivity.connName : (Connectivity.hasWifi ? "Off" : "Offline")
      on: Connectivity.connected
      enabled: Connectivity.hasWifi || Connectivity.connected
      onClicked: root.open = (root.open === "net" ? "" : "net")
      onRightClicked: if (Connectivity.hasWifi) Connectivity.setWifi(!Connectivity.wifiEnabled)
    }
    Tile {
      icon: Connectivity.powered ? "󰂯" : "󰂲"
      label: "Bluetooth"
      sub: !Connectivity.hasAdapter ? "No adapter" : (root.btDevice ? root.btDevice.name : (Connectivity.powered ? "On" : "Off"))
      on: Connectivity.powered
      enabled: Connectivity.hasAdapter
      onClicked: root.open = (root.open === "bt" ? "" : "bt")
      onRightClicked: if (Connectivity.hasAdapter) Connectivity.setBt(!Connectivity.powered)
    }
    Tile {
      icon: Notifs.dnd ? "󰂛" : "󰂚"
      label: "Silent"
      sub: Notifs.dnd ? "On" : "Off"
      on: Notifs.dnd
      onClicked: Notifs.dnd = !Notifs.dnd
    }
    Tile {
      icon: Audio.micMuted ? "󰍭" : "󰍬"
      label: "Mic"
      sub: Audio.micMuted ? "Muted" : "Live"
      on: !Audio.micMuted
      onClicked: Audio.toggleMic()
    }
  }

  // Expanding panel under the tiles: Wi-Fi list or Bluetooth devices
  Rectangle {
    id: panel
    visible: root.open !== ""
    y: root.rowH + Theme.gap
    width: root.width
    height: Math.min(holder.height, 340) + 24
    radius: Theme.radiusMd
    color: Theme.tile
    border.width: 1
    border.color: Theme.edgeSoft
    clip: true

    Loader {
      id: holder
      x: 12; y: 12
      width: parent.width - 24
      height: item ? item.implicitHeight : 0
      active: root.open !== ""
      sourceComponent: root.open === "net" ? netCard : btCard
    }
  }

  Component {
    id: netCard
    NetworkCard { fg: Colors.text; dim: Colors.subtext; accent: Colors.accent; hover: Theme.tileHover }
  }
  Component {
    id: btCard
    BluetoothCard { fg: Colors.text; dim: Colors.subtext; accent: Colors.accent; hover: Theme.tileHover }
  }
}
