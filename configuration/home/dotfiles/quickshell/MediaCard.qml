import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

Rectangle {
    id: card

    readonly property var players: Mpris.players.values.filter(p => p.isPlaying || p.canPlay)
    readonly property var preferred: players.find(p => p.isPlaying) ?? players[0]
    property var selected
    readonly property var player: players.includes(selected) ? selected : preferred

    onPreferredChanged: selected = null

    visible: !!player
    implicitHeight: 76
    radius: 10
    color: "#202020"
    border.color: "#14ffffff"

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 52
            Layout.preferredHeight: 52
            color: "#303030"

            Text {
                anchors.centerIn: parent
                visible: cover.status !== Image.Ready
                text: "󰝚"
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 24
                color: "#aaaaaa"
            }

            Image {
                id: cover
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                clip: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            Text {
                Layout.fillWidth: true
                text: card.player?.trackTitle || card.player?.identity || ""
                textFormat: Text.PlainText
                color: "#eeeeee"
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: card.player?.trackArtist || ""
                textFormat: Text.PlainText
                visible: text.length > 0
                color: "#aaaaaa"
                font.family: "Inter"
                font.pixelSize: 13
                elide: Text.ElideRight
            }
        }

        Row {
            PanelButton {
                iconOnly: true
                text: "󰒮"
                Accessible.name: "Previous"
                enabled: card.player?.canGoPrevious ?? false
                onClicked: card.player.previous()
            }
            PanelButton {
                iconOnly: true
                text: card.player?.isPlaying ? "󰏤" : "󰐊"
                Accessible.name: card.player?.isPlaying ? "Pause" : "Play"
                enabled: card.player?.canTogglePlaying ?? false
                onClicked: card.player.togglePlaying()
            }
            PanelButton {
                iconOnly: true
                text: "󰒭"
                Accessible.name: "Next"
                enabled: card.player?.canGoNext ?? false
                onClicked: card.player.next()
            }
            PanelButton {
                visible: card.players.length > 1
                iconOnly: true
                text: "󰓡"
                Accessible.name: "Switch player"
                onClicked: {
                    const next = (card.players.indexOf(card.player) + 1) % card.players.length;
                    card.selected = card.players[next];
                }
            }
        }
    }
}
