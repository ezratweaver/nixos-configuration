pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Services.Pipewire

Row {
    id: control

    required property PwNode node
    property Item muteSlot
    readonly property bool muteActive: mute.hovered || mute.down
    property bool balance: false
    property int channel: -1
    readonly property var audio: node?.audio
    readonly property bool muted: audio?.muted ?? false
    readonly property bool output: node?.isSink ?? false

    width: parent.width
    leftPadding: muteSlot || balance ? 39 : 9
    height: 24
    spacing: 6
    enabled: !!audio

    PanelButton {
        id: mute
        parent: control.muteSlot ?? control
        visible: !!control.node && !control.balance
        enabled: !!control.audio
        anchors.centerIn: parent === control ? undefined : parent
        height: control.muteSlot ? 30 : control.height
        iconOnly: true
        width: control.muteSlot ? 36 : 24
        leftInset: control.muteSlot ? 5 : 0
        rightInset: leftInset
        topInset: control.muteSlot ? 2 : 0
        bottomInset: topInset
        Accessible.name: control.muted ? "Unmute" : "Mute"
        text: {
            if (control.output)
                return control.muted ? "󰖁" : "󰕾";

            return control.muted ? "󰍭" : "󰍬";
        }
        contentItem: Text {
            text: mute.text
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 16
            color: control.muted ? "#ff9289" : "#eeeeee"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        onClicked: control.audio.muted = !control.muted
    }

    Slider {
        id: slider
        width: parent.width - readout.width - 15 - x
        height: control.height
        padding: 0
        opacity: control.muted ? 0.46 : 1
        stepSize: 0.01
        wheelEnabled: true
        Accessible.name: control.balance ? "Balance" : "Volume"
        value: {
            if (!control.audio)
                return 0;
            if (control.balance) {
                const [left, right] = control.audio.volumes;
                const peak = Math.max(left, right);
                return peak ? 0.5 + (right - left) / (2 * peak) : 0.5;
            }
            if (control.channel < 0)
                return control.audio.volume;

            return control.audio.volumes[control.channel] ?? 0;
        }
        onMoved: {
            if (control.balance) {
                const peak = Math.max(...control.audio.volumes);
                const offset = 2 * value - 1;
                control.audio.volumes = [peak * Math.min(1, 1 - offset), peak * Math.min(1, 1 + offset)];
                return;
            }

            if (control.channel < 0) {
                control.audio.volume = value;
                return;
            }

            const levels = control.audio.volumes.slice();
            levels[control.channel] = value;
            control.audio.volumes = levels;
        }

        PwNodePeakMonitor {
            id: meter
            enabled: !control.balance && !control.muteSlot && control.visible && !control.muted && control.channel < 0 && !control.node?.isStream
            node: enabled ? control.node : null
        }

        background: Rectangle {
            y: (slider.height - height) / 2
            width: slider.width
            height: 6
            radius: 3
            color: "#494949"

            Rectangle {
                visible: !control.balance
                width: parent.width * slider.position
                height: parent.height
                radius: 3
                color: "#eeeeee"
            }

            Rectangle {
                width: parent.width * Math.min(1, meter.peak)
                height: 2
                y: 7
                radius: 1
                color: "#82cc9c"
            }
        }

        handle: Rectangle {
            x: slider.visualPosition * (slider.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: slider.pressed || slider.visualFocus ? 15 : 11
            height: width
            radius: width / 2
            color: "#eeeeee"
        }
    }

    Text {
        id: readout
        width: control.balance ? 42 : 36
        height: control.height
        text: {
            if (!control.balance)
                return Math.round(slider.value * 100) + "%";

            const offset = Math.round(slider.value * 200 - 100);
            if (!offset)
                return "Center";

            return (offset < 0 ? "L " : "R ") + Math.abs(offset);
        }
        color: control.muted ? "#888888" : "#eeeeee"
        font.family: "Inter"
        font.pixelSize: 12
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
    }
}
