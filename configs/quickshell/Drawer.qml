// Drawer.qml — the right-hand panel. Slides in from the screen edge (bar button, or
// `qs ipc call sidebar toggle`), closes on Esc or a click outside.
//
//   header (clock, weather, power)   -> power row (only after you press the power button)
//   now playing (record, eq)
//   quick toggles
//   volume / mic / brightness
//   system rings + CPU history
//   capture, wallpapers, apps, updates
//   notifications
//   power bar (lock, sleep, log out, restart, shut down) pinned to the bottom
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
  id: win

  property bool open: false
  signal closeRequested()
  signal openPopup(string name)

  // 0 = hidden, 1 = fully in; the window stays mapped while it animates out
  property real p: open ? 1 : 0
  Behavior on p { NumberAnimation { duration: Theme.animSlide; easing.type: Easing.OutCubic } }

  visible: open || p > 0.001
  anchors { top: true; right: true; bottom: true }
  margins { top: 46; right: 12; bottom: 12 }
  implicitWidth: 392
  exclusionMode: ExclusionMode.Ignore
  color: "transparent"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  // data sources only run while the drawer is open
  Binding { target: SystemStats; property: "active"; value: win.open }
  Binding { target: MediaPlayers; property: "watching"; value: win.open }
  Binding { target: Connectivity; property: "scanning"; value: win.open }
  Binding { target: Cava; property: "active"; value: win.open && MediaPlayers.playing }
  onOpenChanged: { if (open) { Brightness.refresh(); Updates.refresh() } else powerRow.shown = false }

  Item {
    id: slide
    x: (1 - win.p) * (win.width + 12)
    width: win.width
    height: win.height
    opacity: Math.min(1, win.p * 1.8)

    focus: win.open
    Keys.onEscapePressed: win.closeRequested()

    Rectangle {
      anchors.fill: parent
      radius: Theme.radiusXl
      color: Theme.glass
      border.width: 1
      border.color: Theme.edge
    }

    // power controls pinned to the bottom
    PowerBar {
      id: powerBar
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.pad }
      onCloseDrawer: win.closeRequested()
    }

    Flickable {
      id: flick
      anchors {
        top: parent.top; left: parent.left; right: parent.right; bottom: powerBar.top
        topMargin: Theme.pad; leftMargin: Theme.pad; rightMargin: Theme.pad; bottomMargin: Theme.gap
      }
      contentWidth: width
      contentHeight: col.height
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: col
        width: flick.width
        spacing: Theme.gap

        HeaderCard {
          id: header
          width: col.width
          onPowerClicked: powerRow.shown = !powerRow.shown
          powerOpen: powerRow.shown
        }
        PowerRow {
          id: powerRow
          width: col.width
          onCloseDrawer: win.closeRequested()
        }
        MediaCard { width: col.width; active: win.open }
        ToggleRow { width: col.width }
        ActionRow {
          width: col.width
          onCloseDrawer: win.closeRequested()
          onOpenPopup: name => win.openPopup(name)
        }
        SlidersCard { width: col.width }
        StatsCard {
          width: col.width
          onCloseDrawer: win.closeRequested()
        }
        NotifCard { width: col.width }
      }
    }
  }
}
