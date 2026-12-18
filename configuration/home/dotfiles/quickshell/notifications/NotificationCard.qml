pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import ".."

Rectangle {
    id: card

    required property Notification notification
    property string bodyText: notification.body
    property url badgeSource
    property url fallbackIcon
    readonly property var secondaryActions: notification.actions.filter(action => action.identifier !== "default")
    property var visibleActions: secondaryActions
    property alias dismissButton: dismiss
    readonly property var defaultAction: notification.actions.find(action => action.identifier === "default")
    signal activated
    signal dismissRequested

    implicitHeight: Math.max(64, content.implicitHeight + 24)
    radius: 10
    color: hover.hovered ? "#272727" : "#202020"
    border.color: "#14ffffff"

    HoverHandler {
        id: hover
    }
    MouseArea {
        anchors.fill: parent
        enabled: !!card.defaultAction
        onClicked: {
            card.activated();
            card.defaultAction.invoke();
        }
    }

    RowLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 12
        spacing: 10

        Image {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            visible: status === Image.Ready
            source: avatar.status === Image.Error || avatar.status === Image.Null ? card.fallbackIcon : ""
            fillMode: Image.PreserveAspectFit
        }

        Image {
            id: avatar
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            source: {
                const image = card.notification.image;
                const prefix = "image://icon/";
                if (image.startsWith(prefix)) {
                    const icon = image.slice(prefix.length);
                    if (icon.startsWith("/"))
                        return "file://" + icon;

                    return Quickshell.hasThemeIcon(icon) ? image : "";
                }

                if (image || card.fallbackIcon.toString() || !card.notification.appIcon)
                    return image;

                return Quickshell.iconPath(card.notification.appIcon, true);
            }
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectFit

            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: -4
                width: 20
                height: 20
                radius: 10
                color: card.color
                visible: badge.status === Image.Ready

                Image {
                    id: badge
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: card.notification.image ? card.badgeSource : ""
                    fillMode: Image.PreserveAspectFit
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: card.notification.summary || card.notification.appName
                textFormat: Text.PlainText
                color: "#eeeeee"
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }
            Text {
                Layout.fillWidth: true
                text: card.bodyText
                textFormat: Text.PlainText
                visible: text.length > 0
                color: "#cccccc"
                font.family: "Inter"
                font.pixelSize: 13
                wrapMode: Text.Wrap
            }
            Flow {
                id: actionRow
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: actions.count > 0
                spacing: 8

                Repeater {
                    id: actions
                    model: card.visibleActions

                    PanelButton {
                        required property var modelData
                        text: modelData.text
                        height: 34
                        width: Math.min(implicitWidth + 8, actionRow.width)
                        onClicked: {
                            card.activated();
                            modelData.invoke();
                        }
                    }
                }
            }
        }

        PanelButton {
            id: dismiss
            iconOnly: true
            text: "󰅖"
            Accessible.name: "Dismiss"
            onClicked: card.dismissRequested()
        }
    }
}
