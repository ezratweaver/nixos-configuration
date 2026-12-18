pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

PanelWindow {
    id: osd

    anchors.bottom: true
    margins.bottom: 34
    implicitWidth: 280
    implicitHeight: 54
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.namespace: "desktop-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: dismiss.running || card.opacity > 0

    readonly property string speaker: "M3 9h4l5-4v14l-5-4H3z"
    readonly property string sound: speaker + " M16 9q3 3 0 6 M19 6q6 6 0 12"
    readonly property string silent: speaker + " M16 10l5 5m0-5-5 5"
    readonly property string sun: "M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0 M12 1v2m0 18v2M1 12h2m18 0h2M4 4l1.5 1.5m13 13L20 20M4 20l1.5-1.5m13-13L20 4"
    readonly property string mic: "M9 5a3 3 0 0 1 6 0v7a3 3 0 0 1-6 0z M5 10v2a7 7 0 0 0 14 0v-2M12 19v3"
    readonly property string caps: "M3 12l9-9 9 9h-5v4H8v-4zM8 20h8"

    property string icon: sound
    property string label
    property int level: -1

    property var pendingState

    function showState(path, text, percent = -1) {
        pendingState = {
            icon: path,
            label: text,
            level: percent
        };
        const changingControl = icon !== path || (percent < 0 && text !== label);
        if (dismiss.running && changingControl) {
            if (!fadeOut.running)
                fadeOut.start();
        } else {
            fadeOut.stop();
            applyState();
        }
        dismiss.restart();
    }

    function applyState(): void {
        icon = pendingState.icon;
        label = pendingState.label;
        level = pendingState.level;
        content.opacity = 1;
    }

    NumberAnimation {
        id: fadeOut
        target: content
        property: "opacity"
        to: 0
        duration: 65
        onFinished: osd.applyState()
    }

    function showVolume(audio) {
        if (audio.muted) {
            showState(silent, "Muted");
            return;
        }

        const percent = Math.round(audio.volume * 100);
        showState(sound, percent + "%", percent);
    }

    Timer {
        id: dismiss
        interval: 1500
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property alias controls: controls

    IpcHandler {
        id: controls
        target: "osd"

        function volume(delta: int): void {
            const audio = Pipewire.defaultAudioSink?.audio;
            if (!audio)
                return;

            audio.volume = Math.max(0, Math.min(1, audio.volume + delta / 100));
            osd.showVolume(audio);
        }

        function mute(): void {
            const audio = Pipewire.defaultAudioSink?.audio;
            if (!audio)
                return;

            audio.muted = !audio.muted;
            osd.showVolume(audio);
        }

        function microphone(): void {
            const audio = Pipewire.defaultAudioSource?.audio;
            if (!audio)
                return;

            audio.muted = !audio.muted;
            if (audio.muted)
                osd.showState(osd.mic + " M3 3l18 18", "Mic muted");
            else
                osd.showState(osd.mic, "Mic on");
        }

        function brightness(step: string): void {
            backlight.command = ["brightnessctl", "-c", "backlight", "-m", "set", step];
            backlight.running = true;
        }

        function capsLock(): void {
            capsDelay.restart();
        }
    }

    Process {
        id: backlight
        stdout: SplitParser {
            onRead: line => {
                const value = line.split(",")[3];
                osd.showState(osd.sun, value, parseInt(value));
            }
        }
    }

    // Caps Lock can switch off on release, after the key press binding runs.
    Timer {
        id: capsDelay
        interval: 180
        onTriggered: capsLed.running = true
    }

    Process {
        id: capsLed
        command: ["brightnessctl", "-d", "*::capslock", "get"]
        stdout: SplitParser {
            onRead: value => osd.showState(osd.caps, value === "1" ? "Caps Lock on" : "Caps Lock off")
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        width: content.width + 32
        height: 48
        radius: 14
        color: "#191919"
        border.color: "#20ffffff"
        opacity: dismiss.running ? 1 : 0
        y: 6 * (1 - opacity)

        clip: true

        Behavior on width {
            enabled: dismiss.running
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutQuad
            }
        }

        Row {
            id: content
            anchors.centerIn: parent
            spacing: 14

            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }

            Image {
                width: 20
                height: 20
                sourceSize: Qt.size(width, height)
                source: "data:image/svg+xml," + encodeURIComponent(`
                    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"
                         fill="none" stroke="#eee" stroke-width="1.8"
                         stroke-linecap="round" stroke-linejoin="round">
                        <path d="${osd.icon}"/>
                    </svg>`)
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: osd.level >= 0
                width: 160
                height: 5
                radius: 3
                color: "#414141"

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(100, osd.level)) / 100
                    height: parent.height
                    radius: parent.radius
                    color: "#eeeeee"

                    Behavior on width {
                        enabled: dismiss.running
                        NumberAnimation {
                            duration: 100
                        }
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: osd.label
                width: osd.level >= 0 ? 40 : implicitWidth
                horizontalAlignment: Text.AlignRight
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#eeeeee"
            }
        }
    }
}
