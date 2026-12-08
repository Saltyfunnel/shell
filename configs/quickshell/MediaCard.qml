// MediaCard.qml — now playing: blurred cover backdrop, a spinning record, controls, a progress
// bar and a cava equalizer along the bottom. `active` = the drawer is open (Cava and position
// polling are switched on only then).
import QtQuick

Card {
  id: root

  property bool active: false
  readonly property var player: MediaPlayers.active
  readonly property string art: player?.trackArtUrl ?? ""
  readonly property bool playing: MediaPlayers.playing

  padding: 0
  height: 176

  CoverBackdrop {
    anchors.fill: parent
    source: root.art
    radius: root.radius
    dim: -0.35
  }

  // ---------- the record ----------
  Item {
    id: disc
    x: 16; y: 16
    width: 112; height: 112

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: "#0c0c0c"
      border.width: 2
      border.color: Theme.alpha(Colors.accent, 0.55)
    }
    Item {
      anchors.fill: parent
      anchors.margins: 7
      NumberAnimation on rotation {
        from: 0; to: 360; duration: 16000
        loops: Animation.Infinite
        running: root.active
        paused: !root.playing
      }
      RoundedImage {
        anchors.fill: parent
        radius: width / 2
        source: root.art
        decodeWidth: 224
      }
      Text {
        anchors.centerIn: parent
        visible: root.art === ""
        text: "󰎆"
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 36
      }
    }
    // spindle hole
    Rectangle {
      anchors.centerIn: parent
      width: 16; height: 16; radius: 8
      color: Colors.surface
      border.width: 2
      border.color: Theme.alpha(Colors.accent, 0.7)
    }
  }

  // ---------- title, progress, controls ----------
  Column {
    x: 144; y: 16
    width: parent.width - 144 - 16
    height: 112
    spacing: 6

    Text {
      width: parent.width
      text: root.player ? (root.player.trackTitle || "Unknown") : "Nothing playing"
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 15
      font.bold: true
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      text: root.player ? (root.player.trackArtist || root.player.identity || "") : "Start something in Spotify or a browser"
      color: Colors.subtext
      font.family: Theme.font
      font.pixelSize: 12
      elide: Text.ElideRight
    }

    // progress: time, bar, length (click the bar to seek)
    Item {
      id: prog
      visible: root.player !== null
      width: parent.width
      height: 16

      readonly property real len: root.player?.length ?? 0
      readonly property real pos: root.player?.position ?? 0
      readonly property real frac: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0

      Text {
        id: tPos
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        text: MediaPlayers.fmt(prog.pos)
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 10
      }
      Text {
        id: tLen
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        horizontalAlignment: Text.AlignRight
        text: MediaPlayers.fmt(prog.len)
        color: Colors.subtext
        font.family: Theme.font
        font.pixelSize: 10
      }
      Rectangle {
        id: bar
        anchors.left: tPos.right
        anchors.right: tLen.left
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        height: 5
        radius: 3
        color: Theme.alpha(Colors.text, 0.18)
        Rectangle {
          width: Math.max(5, bar.width * prog.frac)
          height: parent.height
          radius: 3
          color: Colors.accent
          Behavior on width { NumberAnimation { duration: 250 } }
        }
        MouseArea {
          anchors.fill: parent
          anchors.topMargin: -8
          anchors.bottomMargin: -8
          cursorShape: Qt.PointingHandCursor
          onClicked: mouse => {
            const p = root.player
            if (p && p.canSeek && p.positionSupported && p.lengthSupported) p.position = (mouse.x / width) * p.length
          }
        }
      }
    }
  }

  // controls
  Row {
    visible: root.player !== null
    x: 144; y: 82
    width: parent.width - 144 - 16
    spacing: 14
    layoutDirection: Qt.LeftToRight

    Item { width: (parent.width - 3 * 14 - 44 - 2 * 32) / 2; height: 1 }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: 32
      horizontalAlignment: Text.AlignHCenter
      text: "󰒮"
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 22
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.player?.previous() }
    }
    Rectangle {
      width: 44; height: 44; radius: 22
      color: Colors.accent
      Text {
        anchors.centerIn: parent
        text: root.playing ? "󰏤" : "󰐊"
        color: Theme.onAccent
        font.family: Theme.font
        font.pixelSize: 22
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.player?.togglePlaying() }
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: 32
      horizontalAlignment: Text.AlignHCenter
      text: "󰒭"
      color: Colors.text
      font.family: Theme.font
      font.pixelSize: 22
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.player?.next() }
    }
  }

  // ---------- equalizer ----------
  Row {
    id: eq
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.leftMargin: 16
    anchors.rightMargin: 16
    anchors.bottomMargin: 12
    height: 26
    spacing: 2
    visible: root.playing

    Repeater {
      model: Cava.bars
      Item {
        required property int index
        width: (eq.width - (Cava.bars - 1) * eq.spacing) / Cava.bars
        height: eq.height
        Rectangle {
          anchors.bottom: parent.bottom
          width: parent.width
          height: Math.max(2, (Cava.values[parent.index] ?? 0) * eq.height)
          radius: width / 2
          color: Colors.accent
          opacity: 0.55
          Behavior on height { NumberAnimation { duration: 60 } }
        }
      }
    }
  }
}
