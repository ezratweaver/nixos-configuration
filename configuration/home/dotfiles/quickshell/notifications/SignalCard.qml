import Quickshell

NotificationCard {
    readonly property string signalIcon: Quickshell.iconPath("signal-desktop", true)
    readonly property bool showingAppIcon: notification.image === signalIcon || notification.image.endsWith("/signal-desktop.png")

    badgeSource: showingAppIcon ? "" : signalIcon
}
