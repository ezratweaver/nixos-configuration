pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "notifications"

ShellRoot {
    id: root

    property bool open: false
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    ListModel {
        id: popups
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.open = !root.open;
        }
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: notification => {
            if (notification.appName === "Spotify" || (root.open && notification.transient))
                return;

            notification.tracked = true;
            if (root.open || notification.lastGeneration)
                return;

            for (let i = 0; i < popups.count; ++i) {
                if (popups.get(i).notice === notification) {
                    popups.remove(i);
                    break;
                }
            }
            popups.append({
                notice: notification
            });
        }
    }

    onOpenChanged: {
        if (!open) {
            media.menuOpen = false;
            return;
        }

        popups.clear();
        for (const notification of history.slice()) {
            if (notification.transient)
                notification.expire();
        }
    }

    component NotificationWindow: PanelWindow {
        screen: root.focusedScreen
        anchors.top: true
        margins.top: 4
        implicitWidth: 420
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "desktop-notifications"
    }

    NotificationWindow {
        id: panel
        // Keep the Wayland surface stable while the input mask follows the visible panel.
        implicitHeight: Math.max(center.historyHeight, center.playerHeight)
        mask: Region {
            item: center
        }
        visible: root.open
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        HyprlandFocusGrab {
            windows: [panel]
            active: root.open
            onCleared: root.open = false
        }

        Rectangle {
            id: center
            width: parent.width
            readonly property real historyHeight: layout.y + layout.height + 16
            readonly property real playerHeight: media.y + media.height + media.menuHeight + 16
            property real menuProgress: media.menuOpen ? 1 : 0

            height: historyHeight + (playerHeight - historyHeight) * menuProgress
            clip: true
            opacity: root.open ? 1 : 0

            Behavior on opacity {
                enabled: root.open
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on menuProgress {
                id: transition
                enabled: root.open
                NumberAnimation {
                    duration: transition.targetValue ? 200 : 180
                    easing.type: Easing.OutCubic
                }
            }

            radius: 14
            color: "#191919"
            border.color: "#20ffffff"
            focus: root.open
            Keys.onEscapePressed: {
                if (media.menuOpen)
                    media.menuOpen = false;
                else
                    root.open = false;
            }

            MediaCard {
                id: media
                x: 16
                y: 16
                width: parent.width - 32
            }

            Column {
                id: layout
                readonly property bool hasHistory: root.history.length > 0

                x: 16
                y: media.visible ? media.y + media.height : 16
                topPadding: media.visible && hasHistory ? 12 : 0
                width: parent.width - 32
                spacing: 12
                enabled: !media.menuOpen
                visible: opacity > 0
                opacity: Math.max(0, 1 - media.menuFade * 2)

                Rectangle {
                    visible: media.visible && layout.hasHistory
                    width: parent.width
                    height: 1
                    color: "#343434"
                }

                Item {
                    visible: layout.hasHistory
                    width: parent.width
                    height: 30

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        font.family: "Inter"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        color: "#eeeeee"
                    }

                    PanelButton {
                        anchors.right: parent.right
                        text: "Clear all"
                        flat: true
                        onClicked: {
                            for (const notification of root.history.slice())
                                notification.dismiss();
                        }
                    }
                }

                Text {
                    visible: !media.visible && root.history.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "No notifications"
                    font.family: "Inter"
                    font.pixelSize: 14
                    color: "#aaaaaa"
                }

                ListView {
                    width: parent.width
                    height: Math.min(contentHeight, 340)
                    visible: layout.hasHistory
                    spacing: 8
                    clip: true
                    model: root.open ? root.history : null
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    delegate: NotificationDelegate {
                        required property var modelData
                        width: ListView.view.width
                        notification: modelData
                        onActivated: root.open = false
                    }
                }
            }
        }
    }

    NotificationWindow {
        implicitHeight: banners.height
        visible: popups.count > 0

        Column {
            id: banners
            width: parent.width
            spacing: 8

            Repeater {
                model: popups

                NotificationDelegate {
                    id: banner
                    required property int index
                    required property Notification notice
                    notification: notice
                    width: banners.width

                    Connections {
                        target: banner.notification
                        function onClosed(): void {
                            popups.remove(banner.index);
                        }
                    }

                    Timer {
                        interval: {
                            const n = banner.notification;
                            if (n.expireTimeout >= 0)
                                return n.expireTimeout;
                            if (n.urgency === NotificationUrgency.Critical)
                                return 0;

                            return n.urgency === NotificationUrgency.Low ? 5000 : 10000;
                        }
                        running: interval > 0
                        onTriggered: {
                            if (banner.notification.transient)
                                banner.notification.expire();
                            else
                                popups.remove(banner.index);
                        }
                    }
                }
            }
        }
    }
}
