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
        if (!open)
            return;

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
        implicitHeight: center.height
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
            height: layout.height + 24
            radius: 10
            color: "#191919"
            border.color: "#20ffffff"
            focus: root.open
            Keys.onEscapePressed: root.open = false

            Column {
                id: layout
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 10

                Item {
                    width: parent.width
                    height: 30

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        font.family: "Inter"
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: "#eeeeee"
                    }

                    PanelButton {
                        anchors.right: parent.right
                        text: "Clear All"
                        visible: root.history.length > 0
                        onClicked: {
                            for (const notification of root.history.slice())
                                notification.dismiss();
                        }
                    }
                }

                MediaCard {
                    width: parent.width
                }

                ListView {
                    width: parent.width
                    height: Math.min(contentHeight, 340)
                    visible: count > 0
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
