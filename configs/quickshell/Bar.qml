// Bar.qml — the slim top bar: workspaces + window title (left), clock + weather (centre),
// recording / updates / tray / status cluster (right). The cluster opens the drawer.
import Quickshell
import Quickshell.Hyprland
import QtQuick

PanelWindow {
  id: win

  property bool drawerOpen: false
  signal toggleDrawer()

  // month calendar under the clock (see CalendarPopup.qml)
  property bool calOpen: false
  CalendarPopup { bar: win }


  anchors { top: true; left: true; right: true }
  implicitHeight: 40
  color: "transparent"

  component Island: Rectangle {
    height: 30
    radius: 15
    color: Theme.glass
    border.width: 1
    border.color: Theme.edge
  }

  SystemClock { id: clock; precision: SystemClock.Minutes }

  // ---------- LEFT: workspaces + window title ----------
  Island {
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    width: leftRow.implicitWidth + 24

    Row {
      id: leftRow
      anchors.centerIn: parent
      spacing: 14

      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Repeater {
          model: 5
          Rectangle {
            id: dot
            required property int index
            readonly property int wsId: index + 1
            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
            readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
            readonly property bool occupied: (ws?.toplevels?.values?.length ?? 0) > 0

            width: active ? 28 : 10
            height: 10
            radius: 5
            anchors.verticalCenter: parent.verticalCenter
            color: active ? Colors.accent : (occupied ? Colors.subtext : Colors.track)
            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 200 } }

            MouseArea {
              anchors.fill: parent
              anchors.margins: -3
              cursorShape: Qt.PointingHandCursor
              onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + dot.wsId + " })")
            }
          }
        }
      }

      Text {
        visible: text !== ""
        anchors.verticalCenter: parent.verticalCenter
        text: Hyprland.activeToplevel?.title ?? ""
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 13
        elide: Text.ElideRight
        width: Math.min(implicitWidth, 300)
      }
    }
  }

  // ---------- CENTRE: clock + weather (click = calendar) ----------
  Island {
    anchors.centerIn: parent
    width: centreRow.implicitWidth + 28

    Row {
      id: centreRow
      anchors.centerIn: parent
      spacing: 10

      Text {
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Colors.text
        font.family: Theme.font
        font.pixelSize: 14
        font.bold: true
      }
      Text {
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 13
      }
      Text {
        visible: Weather.loaded
        text: Weather.icon + " " + Weather.tempC + "°"
        color: Colors.accent
        font.family: Theme.font
        font.pixelSize: 13
      }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.calOpen = !win.calOpen }
  }

  // ---------- RIGHT: rec, updates, tray, status cluster ----------
  Row {
    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 8
    layoutDirection: Qt.RightToLeft

    // info icon (rightmost) — opens the drawer, scroll = volume
    Island {
      width: clusterRow.implicitWidth + 24
      color: win.drawerOpen ? Colors.accent : Theme.glass

      Row {
        id: clusterRow
        anchors.centerIn: parent
        spacing: 10

        readonly property color fg: win.drawerOpen ? Theme.onAccent : Colors.text

        Text {
          text: "󰣇"
          color: clusterRow.fg
          font.family: Theme.font
          font.pixelSize: 15
        }
        Text {
          visible: SystemStats.hasBattery
          text: (SystemStats.charging ? "󰂄 " : "󰁹 ") + Math.round(SystemStats.batteryPct) + "%"
          color: clusterRow.fg
          font.family: Theme.font
          font.pixelSize: 13
        }
      }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: win.toggleDrawer()
        onWheel: wheel => Audio.setVolume(Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
      }
    }

    // tray
    Island {
      visible: tray.active
      width: tray.implicitWidth + 24
      TrayModule { id: tray; anchors.centerIn: parent }
    }

    // pending updates
    Island {
      visible: Updates.total > 0
      width: updText.implicitWidth + 22
      Text {
        id: updText
        anchors.centerIn: parent
        text: "󰚰 " + Updates.total
        color: Colors.accent
        font.family: Theme.font
        font.pixelSize: 13
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleDrawer() }
    }

    // recording indicator — click to stop
    Island {
      visible: Capture.recording
      width: recText.implicitWidth + 22
      border.color: Theme.danger
      Text {
        id: recText
        anchors.centerIn: parent
        text: "󰑊 " + Capture.elapsedText
        color: Theme.danger
        font.family: Theme.font
        font.pixelSize: 13
        SequentialAnimation on opacity {
          running: Capture.recording
          loops: Animation.Infinite
          NumberAnimation { to: 0.45; duration: 700 }
          NumberAnimation { to: 1.0; duration: 700 }
        }
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Capture.toggleRecord() }
    }
  }
}
