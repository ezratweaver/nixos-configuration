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
    readonly property string googleMessagesPrefix: "messages.google.com\n\n"
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    Osd {
        id: osd
        screen: root.focusedScreen
    }

    Variants {
        model: Quickshell.screens

        StatusBar {
            required property var modelData
            screen: modelData
            onClockClicked: root.open = !root.open
            onVolumeRequested: delta => osd.controls.volume(delta)
            onMuteRequested: osd.controls.mute()
        }
    }

    ListModel {
        id: popups
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.open = !root.open;
        }
    }

    function updatesConversation(previous: Notification, incoming: Notification): bool {
        if (!incoming.body.startsWith(googleMessagesPrefix) || !previous.body.startsWith(googleMessagesPrefix))
            return false;
        if (previous.appName !== incoming.appName || previous.desktopEntry !== incoming.desktopEntry)
            return false;

        const count = /\s+•\s+\d+ new$/;
        const conversation = incoming.summary.replace(count, "");
        return conversation !== incoming.summary && conversation === previous.summary.replace(count, "");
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
                const previous = popups.get(i).notice;
                if (previous !== notification && !root.updatesConversation(previous, notification))
                    continue;

                if (previous !== notification && previous.transient)
                    previous.expire();
                else
                    popups.remove(i);
                break;
            }
            popups.append({
                notice: notification
            });
        }
    }

    onOpenChanged: {
        if (!open)
            return;

        calendar.reset();
        popups.clear();
        for (const notification of history.slice()) {
            if (notification.transient)
                notification.expire();
        }
    }

    component NotificationWindow: PanelWindow {
        screen: root.focusedScreen
        anchors.top: true
        margins.top: 0
        implicitWidth: 420
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "desktop-notifications"
    }

    NotificationWindow {
        id: panel
        implicitWidth: 790
        implicitHeight: 384
        mask: Region {
            item: root.open ? center : null
        }
        visible: root.open || center.opacity > 0
        onVisibleChanged: {
            if (!visible)
                media.menuOpen = false;
        }
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        HyprlandFocusGrab {
            windows: [panel]
            active: root.open
            onCleared: root.open = false
        }

        Rectangle {
            id: center
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - (parent.width - divider.x) * media.menuFade
            height: parent.height
            clip: true
            opacity: motion.opacity
            y: motion.offset
            scale: motion.zoom
            transformOrigin: Item.Top
            layer.enabled: motion.running
            layer.smooth: true

            MenuMotion {
                id: motion
                open: root.open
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

            Rectangle {
                id: divider
                opacity: Math.max(0, 1 - media.menuFade * 4)
                x: 426
                y: 18
                width: 1
                height: parent.height - 36
                color: "#343434"
            }

            MonthCalendar {
                id: calendar
                opacity: divider.opacity
                visible: opacity > 0
                enabled: !media.menuOpen
                anchors.left: divider.right
                width: panel.width - divider.x - divider.width - 36
                anchors.margins: 18
                y: 24
                height: parent.height - 42
            }

            MediaCard {
                id: media
                x: 18
                y: 18
                width: divider.x - 36
                menuHeight: layout.height
            }

            Item {
                id: layout
                readonly property bool hasHistory: root.history.length > 0

                x: media.x
                y: media.visible ? media.y + media.height + 8 : 18
                width: media.width
                height: parent.height - y - 18
                enabled: !media.menuOpen
                visible: opacity > 0
                opacity: Math.max(0, 1 - media.menuFade * 2)

                PanelButton {
                    id: clearButton
                    anchors.bottom: parent.bottom
                    visible: layout.hasHistory
                    text: "Clear all"
                    width: 80
                    height: 34
                    onClicked: historyList.clearAll()

                    background: Rectangle {
                        radius: height / 2
                        color: clearButton.hovered ? "#414141" : "#303030"
                    }
                }

                Item {
                    id: emptyState

                    visible: !layout.hasHistory
                    anchors.fill: parent
                    opacity: visible ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 4 * (1 - emptyState.opacity)
                        spacing: 11

                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 56
                            height: 46
                            source: "notifications/inbox.svg"
                        }

                        Text {
                            text: "No notifications"
                            font.family: "Inter"
                            font.pixelSize: 14
                            color: "#c9c9c9"
                        }
                    }
                }

                ListView {
                    id: historyList

                    function clearAll(): void {
                        if (clearTimer.running)
                            return;

                        clearTimer.pending = root.history.slice();
                        let delay = 0;
                        for (let i = 0; i < count; ++i) {
                            const card = itemAtIndex(i) as NotificationDelegate;
                            if (!card || card.y + card.height <= contentY || card.y >= contentY + height)
                                continue;

                            card.animateExit(delay, null);
                            delay += 30;
                        }

                        clearTimer.interval = 150 + Math.max(0, delay - 30);
                        clearTimer.start();
                    }

                    Timer {
                        id: clearTimer
                        property var pending

                        onTriggered: {
                            for (const notification of pending) {
                                if (root.history.includes(notification))
                                    notification.dismiss();
                            }
                            pending = [];
                        }
                    }

                    width: parent.width
                    height: clearButton.y - 12
                    visible: layout.hasHistory
                    spacing: 8
                    clip: true
                    interactive: !clearTimer.running
                    model: ScriptModel {
                        values: panel.visible ? root.history : []
                    }
                    removeDisplaced: Transition {
                        NumberAnimation {
                            property: "y"
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    delegate: NotificationDelegate {
                        id: historyCard
                        required property var modelData
                        width: ListView.view.width
                        notification: modelData
                        googleMessagesPrefix: root.googleMessagesPrefix
                        onActivated: root.open = false

                        Connections {
                            target: historyCard.notification
                            function onClosed(): void {
                                historyCard.active = false;
                            }
                        }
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
            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
            width: parent.width
            spacing: 8

            Repeater {
                model: popups

                NotificationDelegate {
                    id: banner
                    required property int index
                    required property Notification notice
                    notification: notice
                    googleMessagesPrefix: root.googleMessagesPrefix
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
                        onTriggered: banner.animateExit(0, () => {
                            if (banner.notification.transient)
                                banner.notification.expire();
                            else
                                popups.remove(banner.index);
                        })
                    }
                }
            }
        }
    }
}
