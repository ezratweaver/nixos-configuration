pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: card

    required property Notification notification
    readonly property var defaultAction: notification.actions.find(action => action.identifier === "default")
    signal activated

    implicitHeight: content.implicitHeight + 24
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
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        Image {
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

                if (image || !card.notification.appIcon)
                    return image;

                return Quickshell.iconPath(card.notification.appIcon, true);
            }
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectFit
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
                text: card.notification.body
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
                visible: actions.count > 0
                spacing: 5

                Repeater {
                    id: actions
                    model: card.notification.actions.filter(action => action.identifier !== "default")

                    PanelButton {
                        required property var modelData
                        text: modelData.text
                        width: Math.min(implicitWidth, actionRow.width)
                        onClicked: {
                            card.activated();
                            modelData.invoke();
                        }
                    }
                }
            }
        }

        PanelButton {
            iconOnly: true
            text: "󰅖"
            Accessible.name: "Dismiss"
            onClicked: card.notification.dismiss()
        }
    }
}
