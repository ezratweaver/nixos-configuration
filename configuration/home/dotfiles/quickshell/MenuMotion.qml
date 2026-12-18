import QtQuick

ParallelAnimation {
    id: motion

    required property bool open
    property real offset: -10
    property real zoom: 0.96
    property real opacity: 0

    onOpenChanged: restart()
    onFinished: {
        if (!open) {
            offset = -10;
            zoom = 0.96;
        }
    }

    NumberAnimation {
        target: motion
        property: "offset"
        to: motion.open ? 0 : -6
        duration: motion.open ? 240 : 150
        easing.type: motion.open ? Easing.OutQuint : Easing.InCubic
    }

    NumberAnimation {
        target: motion
        property: "zoom"
        to: motion.open ? 1 : 0.97
        duration: motion.open ? 240 : 150
        easing.type: motion.open ? Easing.OutQuint : Easing.InCubic
    }

    NumberAnimation {
        target: motion
        property: "opacity"
        to: motion.open ? 1 : 0
        duration: motion.open ? 120 : 150
        easing.type: motion.open ? Easing.OutCubic : Easing.InCubic
    }
}
