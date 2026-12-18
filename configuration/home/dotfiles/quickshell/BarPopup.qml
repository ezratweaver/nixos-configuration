pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland

PopupWindow {
    id: popup

    required property PanelWindow bar
    required property Item body
    property MenuMotion motion
    property bool open: false
    property bool tooltip: false
    property real windowBodyHeight: body.height
    property real centerX: 0
    readonly property int popupX: Math.max(8, Math.min(centerX - width / 2, bar.width - width - 8))
    readonly property int padding: tooltip ? 0 : 7

    function showAt(button: Item): void {
        centerX = button.mapToItem(bar.contentItem, button.width / 2, 0).x;
        open = true;
    }

    anchor.window: bar
    anchor.edges: Edges.Top | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.rect.x: popupX
    anchor.rect.y: bar.height - 2
    implicitWidth: body.width + padding * 2
    implicitHeight: windowBodyHeight + padding * 2 + 4
    color: "transparent"
    visible: open || surface.opacity > 0

    HyprlandFocusGrab {
        active: popup.open && !popup.tooltip
        windows: [popup]
        onCleared: popup.open = false
    }

    Rectangle {
        id: surface
        width: parent.width
        height: popup.body.height + popup.padding * 2
        y: popup.motion ? 4 + popup.motion.offset : 4 * opacity
        layer.enabled: popup.motion?.running ?? false
        layer.smooth: true
        transform: Scale {
            origin.x: popup.centerX - popup.popupX
            xScale: popup.motion?.zoom ?? 1
            yScale: xScale
        }

        radius: popup.tooltip ? 9 : 13
        color: "#191919"
        border.color: "#20ffffff"
        enabled: popup.open
        opacity: popup.motion?.opacity ?? (popup.open ? 1 : 0)
        focus: !popup.tooltip
        Keys.onEscapePressed: popup.open = false

        Behavior on opacity {
            enabled: !popup.motion
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Item {
            anchors.fill: parent
            anchors.margins: popup.padding
            children: [popup.body]
        }
    }
}
