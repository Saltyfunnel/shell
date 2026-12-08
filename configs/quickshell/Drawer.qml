import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
  id: win

  property bool open: false
  signal closeRequested()
  signal openPopup(string name)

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

  Binding { target: SystemStats; property: "active"; value: win.open }
  Binding { target: MediaPlayers; property: "watching"; value: win.open }
  Binding { target: Connectivity; property: "scanning"; value: win.open }
  Binding { target: Cava; property: "active"; value: win.open && MediaPlayers.playing }
  onOpenChanged: { if (open) { Brightness.refresh(); Updates.refresh() } }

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

    PowerBar {
      id: powerBar
      z: 2      // hover labels draw above UpdateBar instead of behind it
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.pad }
      onCloseDrawer: win.closeRequested()
    }

    UpdateBar {
      id: updateBar
      anchors {
        left: parent.left; right: parent.right; bottom: powerBar.top
        leftMargin: Theme.pad; rightMargin: Theme.pad; bottomMargin: Theme.gap
      }
      onCloseDrawer: win.closeRequested()
    }

    Flickable {
      id: flick
      anchors {
        top: parent.top; left: parent.left; right: parent.right; bottom: updateBar.top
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

        HeaderCard { width: col.width }
        MediaCard { width: col.width; active: win.open }
        SlidersCard { width: col.width }
        ToggleRow { width: col.width }
        ActionRow {
          width: col.width
          onCloseDrawer: win.closeRequested()
          onOpenPopup: name => win.openPopup(name)
        }
        StatsCard {
          width: col.width
          onCloseDrawer: win.closeRequested()
        }
        NotifCard { width: col.width }
      }
    }
  }
}
