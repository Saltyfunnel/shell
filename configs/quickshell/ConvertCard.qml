// ConvertCard.qml — type a sum or a unit conversion and get the answer as you type.
//   12*7            5 mi in km            72 f to c            10 st in kg
// Enter or a click on the answer copies it. Units: length, mass, volume (UK gallon/pint),
// speed, temperature, data size and time.
import Quickshell
import QtQuick

Item {
  id: root

  property bool shown: true
  property string result: ""

  readonly property int expandedHeight: body.height + 28
  implicitHeight: shown ? expandedHeight : 0
  height: implicitHeight
  visible: shown || height > 0.5
  clip: true

  Behavior on height {
    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
  }

  onShownChanged: {
    if (shown) {
      focusReset.restart()
    } else {
      input.focus = false
    }
  }

  Timer {
    id: focusReset
    interval: 120
    onTriggered: if (root.shown) input.forceActiveFocus()
  }

  // unit -> [dimension, size in the base unit]
  readonly property var units: {
    const t = {}
    const add = (dim, factor, names) => { for (const n of names.split(" ")) t[n] = [dim, factor] }
    add("length", 1,            "m meter meters metre metres")
    add("length", 1000,         "km kilometer kilometers kilometre kilometres")
    add("length", 0.01,         "cm")
    add("length", 0.001,        "mm")
    add("length", 1609.344,     "mi mile miles")
    add("length", 0.9144,       "yd yard yards")
    add("length", 0.3048,       "ft foot feet")
    add("length", 0.0254,       "in inch inches")
    add("mass", 1,              "kg kilogram kilograms")
    add("mass", 0.001,          "g gram grams")
    add("mass", 0.000001,       "mg")
    add("mass", 0.45359237,     "lb lbs pound pounds")
    add("mass", 0.028349523125, "oz ounce ounces")
    add("mass", 6.35029318,     "st stone")
    add("volume", 1,            "l liter liters litre litres")
    add("volume", 0.001,        "ml")
    add("volume", 4.54609,      "gal gallon gallons")
    add("volume", 3.785411784,  "usgal")
    add("volume", 0.56826125,   "pt pint pints")
    add("volume", 0.0284130625, "floz")
    add("speed", 1,             "mps m/s")
    add("speed", 0.2777777778,  "kph kmh km/h")
    add("speed", 0.44704,       "mph")
    add("speed", 0.5144444444,  "kn kt knot knots")
    add("data", 1,              "b byte bytes")
    add("data", 1e3,            "kb")
    add("data", 1e6,            "mb")
    add("data", 1e9,            "gb")
    add("data", 1e12,           "tb")
    add("data", 1024,           "kib")
    add("data", 1048576,        "mib")
    add("data", 1073741824,     "gib")
    add("time", 1,              "s sec secs second seconds")
    add("time", 60,             "min mins minute minutes")
    add("time", 3600,           "h hr hrs hour hours")
    add("time", 86400,          "d day days")
    add("time", 604800,         "wk week weeks")
    add("temp", 0,              "c celsius")
    add("temp", 0,              "f fahrenheit")
    add("temp", 0,              "k kelvin")
    return t
  }

  function fmt(r) { return String(Number(r.toPrecision(7))) }

  function toC(v, u) { return (u === "f" || u === "fahrenheit") ? (v - 32) * 5 / 9
                            : (u === "k" || u === "kelvin") ? v - 273.15 : v }
  function fromC(c, u) { return (u === "f" || u === "fahrenheit") ? c * 9 / 5 + 32
                              : (u === "k" || u === "kelvin") ? c + 273.15 : c }

  function evaluate(text) {
    const t = text.toLowerCase().replace(/\u00b0/g, "").replace(/,/g, "").trim()
    if (t === "") return ""

    const m = t.match(/^([-+]?(?:\d+\.?\d*|\.\d+))\s*([a-z\/]+)\s+(?:in|to|as|->)\s+([a-z\/]+)$/)
    if (m) {
      const v = parseFloat(m[1]), a = units[m[2]], b = units[m[3]]
      if (!a || !b) return "Unknown unit"
      if (a[0] !== b[0]) return "Can\u2019t convert " + a[0] + " to " + b[0]
      const r = a[0] === "temp" ? fromC(toC(v, m[2]), m[3]) : v * a[1] / b[1]
      return fmt(r) + " " + m[3]
    }

    // plain arithmetic (digits and operators only)
    if (/^[0-9+\-*\/().%\s^]+$/.test(t) && /\d/.test(t)) {
      try {
        const r = eval(t.replace(/\^/g, "**"))
        if (typeof r === "number" && isFinite(r)) return fmt(r)
      } catch (e) {}
    }
    return ""
  }

  function copy() {
    if (result !== "" && result !== "Unknown unit" && !result.startsWith("Can"))
      Quickshell.execDetached(["wl-copy", result])
  }

  Rectangle {
    id: card
    width: parent.width
    height: root.expandedHeight
    y: root.shown ? 0 : -height * 0.35
    opacity: root.shown ? 1 : 0
    radius: Theme.radiusMd
    color: Theme.tile
    border.width: 1
    border.color: Theme.edgeSoft

    Behavior on y {
      NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
      NumberAnimation { duration: 180 }
    }

    Column {
      id: body
      x: 14; y: 14
      width: parent.width - 28
      spacing: 8

      Row {
        spacing: 8
        Text {
          text: "󰃬"
          color: Colors.accent
          font.family: Theme.font
          font.pixelSize: 16
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          text: "Convert & calculate"
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Rectangle {
        width: parent.width
        height: 32
        radius: 16
        color: Theme.glass
        border.width: 1
        border.color: input.activeFocus ? Colors.accent : Theme.edgeSoft

        TextInput {
          id: input
          anchors.fill: parent
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          verticalAlignment: TextInput.AlignVCenter
          color: Colors.text
          font.family: Theme.font
          font.pixelSize: 13
          clip: true
          selectByMouse: true
          onTextChanged: root.result = root.evaluate(text)
          Keys.onReturnPressed: root.copy()
          Keys.onEnterPressed: root.copy()
          Text {
            visible: input.text === ""
            text: "5 mi in km  \u00b7  72 f to c  \u00b7  12*7"
            color: Colors.subtext
            font: input.font
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      Item {
        width: parent.width
        height: 24
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.result !== "" ? "= " + root.result : "Type a sum or a conversion"
          color: root.result !== "" ? Colors.accent : Colors.subtext
          font.family: Theme.font
          font.pixelSize: root.result !== "" ? 16 : 11
          font.bold: root.result !== ""
          elide: Text.ElideRight
          width: parent.width - 60
        }
        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: root.result !== ""
          text: "copy"
          color: Colors.subtext
          font.family: Theme.font
          font.pixelSize: 10
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.copy()
        }
      }
    }
  }
}
