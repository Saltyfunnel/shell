// CalendarPopup.qml — weather and a month calendar that slide down under the clock.
// State lives in Bar.qml (bar.calOpen). Scroll or use the arrows to change month;
// click the month title to jump back to today.
import Quickshell
import Quickshell.Hyprland
import QtQuick

PanelWindow {
  id: cal

  required property var bar
  readonly property bool shown: bar.calOpen

  property date viewDate: new Date()          // any day inside the month being shown
  readonly property date today: clk.date
  SystemClock { id: clk; precision: SystemClock.Minutes }

  function shift(n) { viewDate = new Date(viewDate.getFullYear(), viewDate.getMonth() + n, 1) }
  function reset() { const d = new Date(); viewDate = new Date(d.getFullYear(), d.getMonth(), 1) }
  onShownChanged: if (shown) reset()
  Component.onCompleted: reset()

  // 6 weeks, Monday first, so the height never jumps between months
  readonly property var cells: {
    const y = viewDate.getFullYear(), m = viewDate.getMonth()
    const offset = (new Date(y, m, 1).getDay() + 6) % 7
    const t = today
    const out = []
    for (let i = 0; i < 42; i++) {
      const d = new Date(y, m, 1 - offset + i)
      out.push({
        day: d.getDate(),
        inMonth: d.getMonth() === m,
        isToday: d.getDate() === t.getDate() && d.getMonth() === t.getMonth()
                 && d.getFullYear() === t.getFullYear()
      })
    }
    return out
  }

  screen: bar.screen
  anchors { top: true }                       // top only = centred, like the clock
  margins { top: 38 }
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  implicitWidth: 300
  implicitHeight: panel.height
  visible: shown || panel.y > -panel.height + 1

  // click outside closes it (clicks on the bar itself are allowed)
  HyprlandFocusGrab {
    windows: [cal, cal.bar]
    active: cal.shown
    onCleared: cal.bar.calOpen = false
  }

  Rectangle {
    id: panel
    width: parent.width
    height: body.height + 24
    radius: Theme.radiusMd
    color: Theme.glass
    border.width: 1
    border.color: Theme.edge
    opacity: cal.shown ? 1 : 0
    y: cal.shown ? 0 : -height
    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 160 } }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.NoButton
      onWheel: wheel => cal.shift(wheel.angleDelta.y > 0 ? -1 : 1)
    }

    Column {
      id: body
      x: 12; y: 12
      width: parent.width - 24
      spacing: 6

      // weather (tap it for the next few hours)
      WeatherCard {
        width: parent.width
        embedded: true
      }
      Rectangle { width: parent.width; height: 1; color: Theme.edgeSoft }

      // header: < Month Year >
      Item {
        width: parent.width
        height: 30

        Rectangle {
          id: prev
          width: 30; height: 30; radius: 15
          color: pm.containsMouse ? Theme.tileHover : "transparent"
          Text { anchors.centerIn: parent; text: "‹"; color: Colors.text; font.family: Theme.font; font.pixelSize: 18 }
          MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift(-1) }
        }
        Text {
          anchors.centerIn: parent
          text: Qt.formatDate(cal.viewDate, "MMMM yyyy")
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 14
          font.bold: true
          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: cal.reset()
          }
        }
        Rectangle {
          anchors.right: parent.right
          width: 30; height: 30; radius: 15
          color: nm.containsMouse ? Theme.tileHover : "transparent"
          Text { anchors.centerIn: parent; text: "›"; color: Colors.text; font.family: Theme.font; font.pixelSize: 18 }
          MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cal.shift(1) }
        }
      }

      // weekday labels
      Row {
        Repeater {
          model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
          Text {
            required property string modelData
            width: body.width / 7
            horizontalAlignment: Text.AlignHCenter
            text: modelData
            color: Colors.subtext
            font.family: Theme.font
            font.pixelSize: 11
          }
        }
      }

      // day grid
      Grid {
        columns: 7
        Repeater {
          model: cal.cells
          Item {
            id: cell
            required property var modelData
            width: body.width / 7
            height: 32

            Rectangle {
              anchors.centerIn: parent
              width: 28; height: 28; radius: 14
              color: cell.modelData.isToday ? Colors.accent : "transparent"
            }
            Text {
              anchors.centerIn: parent
              text: cell.modelData.day
              color: cell.modelData.isToday ? Theme.onAccent
                   : (cell.modelData.inMonth ? Colors.text : Colors.subtext)
              opacity: (cell.modelData.inMonth || cell.modelData.isToday) ? 1 : 0.4
              font.family: Theme.font
              font.pixelSize: 12
              font.bold: cell.modelData.isToday
            }
          }
        }
      }
    }
  }
}
