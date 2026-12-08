// Toasts.qml — one notification at a time, top right under the bar.
// Hover to keep it, click to dismiss. Hidden while the drawer is open (it lists them anyway).
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
  id: win

  property bool drawerOpen: false

  visible: Notifs.current !== null && !drawerOpen
  anchors { top: true; right: true }
  margins { top: 46; right: 12 }
  implicitWidth: 352
  implicitHeight: 92
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay

  property var n: Notifs.current

  Rectangle {
    id: toast
    width: parent.width
    height: parent.height
    radius: Theme.radiusLg
    color: Theme.glass
    border.width: 1
    border.color: win.n && win.n.urgent ? Theme.danger : Theme.edge

    // slide in from the right each time a new one arrives
    property real slide: 0
    x: slide
    opacity: 1 - Math.min(1, slide / 120)
    NumberAnimation { id: slideIn; target: toast; property: "slide"; from: 120; to: 0; duration: 260; easing.type: Easing.OutCubic }
    Connections { target: Notifs; function onCurrentChanged() { if (Notifs.current) slideIn.restart() } }

    Row {
      anchors.fill: parent
      anchors.margins: 14
      spacing: 12

      Rectangle {
        width: 44; height: 44; radius: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Colors.track
        Image {
          anchors.fill: parent
          anchors.margins: 4
          source: win.n ? win.n.icon : ""
          fillMode: Image.PreserveAspectFit
          sourceSize: Qt.size(88, 88)
          visible: status === Image.Ready
        }
        Text {
          anchors.centerIn: parent
          visible: !win.n || win.n.icon === ""
          text: "󰂚"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 20
        }
      }

      Column {
        width: parent.width - 56
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
          width: parent.width
          text: win.n ? (win.n.app !== "" ? win.n.app : "Notification") : ""
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 11
          elide: Text.ElideRight
        }
        Text {
          width: parent.width
          text: win.n ? win.n.summary : ""
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
          font.bold: true
          elide: Text.ElideRight
        }
        Text {
          width: parent.width
          visible: text !== ""
          text: win.n ? win.n.body : ""
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 12
          elide: Text.ElideRight
          maximumLineCount: 2
          wrapMode: Text.Wrap
          textFormat: Text.PlainText
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: Notifs.paused = true
      onExited: Notifs.paused = false
      onClicked: { Notifs.paused = false; Notifs.dismissToast() }
    }
  }
}
