import QtQuick
import QtQuick.Controls.Basic

Button {
    id: button

    property bool iconOnly: false

    implicitHeight: 30
    implicitWidth: iconOnly ? 30 : label.implicitWidth + 20
    opacity: enabled ? 1 : 0.35

    contentItem: Text {
        id: label
        text: button.text
        color: "#eeeeee"
        font.family: button.iconOnly ? "JetBrainsMono Nerd Font Propo" : "Inter"
        font.pixelSize: button.iconOnly ? 17 : 13
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: 7
        color: button.hovered || button.down ? "#333333" : "transparent"
        border.color: button.iconOnly ? "transparent" : "#20ffffff"
    }
}
