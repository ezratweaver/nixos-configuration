pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets

Rectangle {
    id: card
    radius: 10
    color: "#202020"
    border.color: "#14ffffff"

    required property real menuHeight
    property bool menuOpen: false

    readonly property var players: Mpris.players.values.filter(p => p.isPlaying || p.canPlay)
    readonly property var preferred: players.find(p => p.isPlaying) ?? players[0]
    property var selected
    readonly property var player: players.includes(selected) ? selected : preferred

    readonly property string artwork: player?.trackArtUrl ?? ""
    readonly property string remoteArtwork: /^https?:\/\//i.test(artwork) ? artwork : ""

    onRemoteArtworkChanged: {
        if (remoteArtwork)
            download.artworkUrl = remoteArtwork;
    }

    onPreferredChanged: {
        if (selected)
            selected = null;
    }

    visible: !!player
    implicitHeight: 64
    property real menuFade: menuOpen ? 1 : 0

    Behavior on menuFade {
        NumberAnimation {
            duration: 280
            easing.type: Easing.InOutCubic
        }
    }

    onPlayersChanged: {
        if (players.length < 2)
            menuOpen = false;
    }

    Instantiator {
        id: download
        property string artworkUrl: ""
        model: artworkUrl ? [artworkUrl] : []

        delegate: Process {
            required property string modelData
            property string image: ""

            command: ["curl", "-qfgsSL", "--proto", "=http,https", "--max-time", "10", "--max-filesize", "5M", modelData]
            running: true
            stdout: StdioCollector {
                id: bytes
            }

            onExited: code => {
                if (code === 0)
                    image = "data:application/octet-stream;base64," + Qt.btoa(bytes.data);
                else {
                    console.warn("Artwork download failed", code);
                    download.artworkUrl = "";
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        ClippingRectangle {
            radius: 6
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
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
                source: card.remoteArtwork ? (download.object?.image ?? "") : card.artwork
                asynchronous: !card.remoteArtwork
                fillMode: Image.PreserveAspectCrop
            }

            Button {
                anchors.fill: parent
                enabled: card.players.length > 1
                hoverEnabled: true
                Accessible.name: "Choose player"
                onClicked: card.menuOpen = !card.menuOpen
                opacity: enabled && (hovered || visualFocus || card.menuOpen) ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }

                background: Rectangle {
                    color: "#88000000"
                }
                contentItem: Text {
                    text: "󰓡"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 22
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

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
                color: "#cccccc"
                font.family: "Inter"
                font.pixelSize: 13
                elide: Text.ElideRight
            }
        }

        RowLayout {
            spacing: 2

            PanelButton {
                iconOnly: true
                hoverEnabled: false
                text: "󰒮"
                Accessible.name: "Previous"
                enabled: card.player?.canGoPrevious ?? false
                onClicked: card.player.previous()
            }
            PanelButton {
                iconOnly: true
                hoverEnabled: false
                highlighted: true
                text: card.player?.isPlaying ? "󰏤" : "󰐊"
                Accessible.name: card.player?.isPlaying ? "Pause" : "Play"
                enabled: card.player?.canTogglePlaying ?? false
                onClicked: card.player.togglePlaying()
            }
            PanelButton {
                iconOnly: true
                hoverEnabled: false
                text: "󰒭"
                Accessible.name: "Next"
                enabled: card.player?.canGoNext ?? false
                onClicked: card.player.next()
            }
        }
    }

    Column {
        id: menu
        y: card.height + 8
        width: card.width
        enabled: card.menuOpen
        opacity: Math.max(0, card.menuFade * 2 - 1)
        visible: opacity > 0

        Rectangle {
            width: parent.width
            height: 1
            color: "#343434"
        }

        Item {
            width: 1
            height: 8
        }

        ListView {
            width: card.width
            height: Math.min(contentHeight, card.menuHeight - y)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: card.players
            ScrollBar.vertical: ScrollBar {}

            delegate: Button {
                id: option
                required property var modelData
                readonly property string appId: modelData.desktopEntry || modelData.identity
                width: card.width
                height: 40
                leftPadding: 12
                rightPadding: 36
                text: modelData.identity
                checked: modelData === card.player

                contentItem: RowLayout {
                    spacing: 12

                    Image {
                        Layout.preferredWidth: 21
                        Layout.preferredHeight: 21
                        source: {
                            const icon = DesktopEntries.heuristicLookup(option.appId)?.icon;
                            const fallback = option.appId === "spotify" ? "spotify-client" : option.appId;
                            return Quickshell.iconPath(icon || fallback, true);
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: option.text
                        textFormat: Text.PlainText
                        font.family: "Inter"
                        font.pixelSize: 14
                        color: "#eeeeee"
                        elide: Text.ElideRight
                    }
                }

                onClicked: {
                    card.selected = modelData;
                    card.menuOpen = false;
                }

                background: Rectangle {
                    radius: 8
                    color: {
                        if (option.hovered || option.visualFocus)
                            return "#303030";

                        return option.checked ? "#252525" : "transparent";
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    visible: option.checked
                    text: "✓"
                    color: "#eeeeee"
                    font.pixelSize: 16
                }
            }
        }
    }
}
