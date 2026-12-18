pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: statusBar

    signal clockClicked
    signal volumeRequested(int delta)
    signal muteRequested

    anchors {
        left: true
        right: true
        top: true
    }
    implicitHeight: 42
    exclusiveZone: 42
    color: "transparent"
    WlrLayershell.namespace: "desktop-bar"

    function openSettings(program: string): void {
        Hyprland.dispatch("exec [float; center] " + program);
    }

    component BarButton: MouseArea {
        id: button

        property string label
        property string hint
        property string detail
        property bool critical: false

        width: Math.max(36, caption.implicitWidth + 20)
        height: 30
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: {
                if (button.critical)
                    return "#b62324";

                return button.containsMouse ? "#1affffff" : "transparent";
            }

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Text {
            id: caption
            anchors.centerIn: parent
            text: button.label
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 17
            color: "#eeeeee"
        }

        Timer {
            id: hintDelay
            interval: 240
            onTriggered: {
                if (profiles.open || trayMenu.open || audioPopup.open)
                    return;

                hintText.text = button.hint;
                hintDetail.text = button.detail;
                tooltip.showAt(button);
            }
        }

        onEntered: {
            if (hint.length)
                hintDelay.start();
        }
        onExited: hideHint()
        onPressed: hideHint()

        function hideHint(): void {
            hintDelay.stop();
            tooltip.open = false;
        }
    }

    BarPopup {
        id: tooltip
        bar: statusBar
        tooltip: true
        body: Row {
            spacing: 8
            leftPadding: 12
            rightPadding: 12
            topPadding: 8
            bottomPadding: 8

            Text {
                id: hintText
                width: Math.min(implicitWidth, 320)
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: "Inter"
                font.pixelSize: 13
                color: "#eeeeee"
            }

            Text {
                id: hintDetail
                visible: text.length > 0
                font.family: "Inter"
                font.pixelSize: 13
                color: "#aaaaaa"
            }
        }
    }

    AudioPopup {
        id: audioPopup
        bar: statusBar
    }

    PowerMenu {
        id: profiles
        bar: statusBar
    }

    TrayMenu {
        id: trayMenu
        bar: statusBar
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        radius: 10
        border.color: "#14ffffff"
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#1b1b1b"
            }
            GradientStop {
                position: 1
                color: "#191919"
            }
        }

        Workspaces {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            screen: statusBar.screen
        }

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        BarButton {
            anchors.centerIn: parent
            label: Qt.formatDateTime(clock.date, "dd MMM hh:mm AP")
            onClicked: statusBar.clockClicked()
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            BarButton {
                id: battery
                readonly property var device: UPower.displayDevice
                readonly property int percent: Math.round(device.percentage * 100)
                readonly property string icon: {
                    if (device.state === UPowerDeviceState.Charging)
                        return "󰂄";

                    return ["󰁻", "󰁼", "󰁾", "󰂀", "󰂂", "󰁹"][Math.round(device.percentage * 5)];
                }
                readonly property string remaining: {
                    const seconds = UPower.onBattery ? device.timeToEmpty : device.timeToFull;
                    if (seconds <= 0)
                        return "";

                    const hours = Math.floor(seconds / 3600);
                    const minutes = Math.floor(seconds / 60) % 60;
                    return hours + " h " + minutes + (UPower.onBattery ? " min left" : " min to full");
                }

                visible: device.isPresent
                critical: UPower.onBattery && percent <= 5
                label: icon + " " + percent + "%"
                hint: PowerProfile.toString(PowerProfiles.profile)
                detail: remaining
                onClicked: profiles.showAt(battery)
            }

            BarButton {
                id: speaker
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property var audio: sink?.audio
                label: audio && !audio.muted ? "󰕾" : "󰖁"
                hint: sink?.description ?? ""
                detail: audio ? Math.round(audio.volume * 100) + "%" : ""
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton)
                        statusBar.muteRequested();
                    else
                        audioPopup.showAudio(speaker, mouse.button === Qt.RightButton);
                }
                onWheel: wheel => {
                    if (wheel.angleDelta.y)
                        statusBar.volumeRequested(wheel.angleDelta.y > 0 ? 5 : -5);
                }
            }

            BarButton {
                readonly property var adapter: Bluetooth.defaultAdapter
                readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
                visible: !!adapter
                label: {
                    if (!adapter?.enabled)
                        return "󰂲";

                    return connected.length ? "󰂱" : "󰂯";
                }
                hint: connected.map(d => d.name).join("\n")
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        adapter.enabled = !adapter.enabled;
                    else
                        statusBar.openSettings("adw-bluetooth");
                }
            }

            BarButton {
                readonly property var devices: Networking.devices.values
                readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected)
                readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected)
                readonly property var network: wifi?.networks.values.find(n => n.connected)
                label: {
                    if (wired)
                        return "";

                    return wifi ? "" : "";
                }
                hint: {
                    if (wired)
                        return wired.name;

                    return network?.name ?? "Disconnected";
                }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton)
                        Networking.wifiEnabled = !Networking.wifiEnabled;
                    else
                        statusBar.openSettings("nmgui");
                }
            }

            Item {
                visible: tray.count > 0
                width: 12
                height: 30
                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: 16
                    color: "#343434"
                }
            }

            Repeater {
                id: tray
                model: SystemTray.items.values.filter(item => item.status !== Status.Passive)

                BarButton {
                    id: trayButton
                    required property SystemTrayItem modelData
                    hint: modelData?.tooltipTitle || modelData?.title || ""
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) {
                            modelData.secondaryActivate();
                            return;
                        }
                        if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                            modelData.activate();
                            return;
                        }

                        if (modelData.hasMenu)
                            trayMenu.showMenu(trayButton, modelData.menu);
                    }
                    onWheel: wheel => modelData.scroll(wheel.angleDelta.y, false)

                    Image {
                        anchors.centerIn: parent
                        source: trayButton.modelData ? trayButton.modelData.icon : ""
                        sourceSize: Qt.size(16, 16)
                        width: 16
                        height: 16
                    }
                }
            }
        }
    }
}
