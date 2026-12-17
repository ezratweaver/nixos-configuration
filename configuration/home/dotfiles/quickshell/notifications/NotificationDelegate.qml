pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications

Loader {
    id: selector

    required property Notification notification
    readonly property string googleMessagesPrefix: "messages.google.com\n\n"
    signal activated

    sourceComponent: {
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
