// Theme.qml — shared sizes, timings and the "glass" look. Colours come from Colors.qml (matugen).
pragma Singleton
import Quickshell
import QtQuick

Singleton {
  readonly property string font: "Hack Nerd Font"

  // corner radii
  readonly property int radiusXl: 24     // the drawer itself
  readonly property int radiusLg: 18
  readonly property int radiusMd: 16     // tiles
  readonly property int radiusSm: 10

  readonly property int pad: 14          // inside the drawer
  readonly property int gap: 10          // between tiles
  readonly property int animFast: 150
  readonly property int animNormal: 250
  readonly property int animSlide: 340

  // glass: wallpaper shows through (the blur comes from the Hyprland layer rule)
  readonly property real glassAlpha: 0.80
  readonly property real tileAlpha: 0.60

  function lum(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b }
  function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

  readonly property color glass: alpha(Colors.surface, glassAlpha)
  readonly property color tile: alpha(Colors.card, tileAlpha)
  readonly property color tileHover: alpha(Colors.card, 0.95)
  readonly property color edge: alpha(Colors.accent, 0.22)
  readonly property color edgeSoft: alpha(Colors.text, 0.06)
  readonly property color onAccent: lum(Colors.accent) > 0.5 ? Colors.surface : Colors.text
  readonly property color danger: "#ff5f6d"
}
