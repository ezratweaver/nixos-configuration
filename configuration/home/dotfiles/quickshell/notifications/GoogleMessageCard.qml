import QtQuick
import QtQuick.Layouts

NotificationCard {
    id: card

    required property string messagePrefix

    bodyText: notification.body.slice(messagePrefix.length)
    badgeSource: "google-messages.png"
    fallbackIcon: badgeSource
    visibleActions: secondaryActions.filter(action => action.identifier !== "settings")

    states: State {
        name: "withMessage"
        when: card.bodyText.length > 0

        PropertyChanges {
            target: card.dismissButton
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: -6
        }
    }
}
