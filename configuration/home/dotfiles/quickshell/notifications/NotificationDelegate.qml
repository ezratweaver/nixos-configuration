pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications

Loader {
    id: selector

    required property Notification notification
    readonly property string googleMessagesPrefix: "messages.google.com\n\n"
    signal activated

    enabled: !exitAnimation.running && opacity > 0
    transform: Translate {
        x: 16 * (1 - selector.opacity)
    }

    function animateExit(delay, action) {
        pause.duration = delay;
        exitAnimation.action = action;
        exitAnimation.restart();
    }

    Connections {
        target: selector.item
        function onDismissRequested(): void {
            selector.animateExit(0, () => selector.notification.dismiss());
        }
    }

    SequentialAnimation {
        id: exitAnimation
        property var action

        PauseAnimation {
            id: pause
        }

        NumberAnimation {
            target: selector
            property: "opacity"
            to: 0
            duration: 150
            easing.type: Easing.OutCubic
        }

        onFinished: {
            if (action)
                action();
        }
    }

    sourceComponent: {
        if (!notification)
            return null;

        if (notification.body.startsWith(googleMessagesPrefix))
            return googleMessage;

        if (notification.desktopEntry === "signal" || notification.appName === "Signal")
            return signalMessage;

        return standard;
    }

    Component {
        id: standard

        NotificationCard {
            notification: selector.notification
            onActivated: selector.activated()
        }
    }

    Component {
        id: googleMessage

        GoogleMessageCard {
            notification: selector.notification
            messagePrefix: selector.googleMessagesPrefix
            onActivated: selector.activated()
        }
    }

    Component {
        id: signalMessage

        SignalCard {
            notification: selector.notification
            onActivated: selector.activated()
        }
    }
}
