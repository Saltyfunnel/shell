// shell.qml — Edge: a slim top bar plus a slide-out drawer on the right.
//
// Keybinds (hyprland.lua):
//   hl.bind(mod .. " + Tab", hl.dsp.exec_cmd("qs ipc call sidebar toggle"))
//   hl.bind(mod .. " + D",   hl.dsp.exec_cmd("qs ipc call launcher toggle"))
//   hl.bind(mod .. " + W",   hl.dsp.exec_cmd("qs ipc call WallpaperPicker toggle"))
// Blur behind the glass: layer rule for namespace "^quickshell$" (see README).
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

ShellRoot {
  id: root

  // which overlay is open: "", "sidebar", "launcher" or "wallpaper" (only one at a time)
  property string openPopup: ""
  function toggle(name) { root.openPopup = root.openPopup === name ? "" : name }

  Launcher {
    id: launcher
    openPopup: root.openPopup
    onToggle: name => root.toggle(name)
  }

  WallpaperPicker {
    id: wallpaperPicker
    openPopup: root.openPopup
    onToggle: name => root.toggle(name)
  }

  Bar {
    id: bar
    drawerOpen: root.openPopup === "sidebar"
    onToggleDrawer: root.toggle("sidebar")
  }

  Drawer {
    id: drawer
    open: root.openPopup === "sidebar"
    onCloseRequested: root.openPopup = ""
    onOpenPopup: name => root.openPopup = name
  }

  Toasts { drawerOpen: root.openPopup === "sidebar" }

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.toggle("launcher") }
  }
  IpcHandler {
    target: "sidebar"
    function toggle(): void { root.toggle("sidebar") }
    function open(): void { root.openPopup = "sidebar" }
    function close(): void { root.openPopup = "" }
  }

  // click anywhere else and whatever is open closes
  HyprlandFocusGrab {
    active: root.openPopup !== ""
    windows: [bar, drawer, launcher.popup, wallpaperPicker.popup]
    onCleared: root.openPopup = ""
  }
}
