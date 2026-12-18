pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Item {
    id: calendar
    clip: true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    property int offset: 0
    property int targetOffset: 0
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)

    property date previousMonth: month
    property int direction: 0
    property real progress: 1

    function reset(): void {
        slide.stop();
        progress = 1;
        targetOffset = 0;
        offset = 0;
    }

    function navigate(step: int): void {
        targetOffset = step === 0 ? 0 : targetOffset + step;
        if (step === 0 || !slide.running)
            showTarget(step);
    }

    function showTarget(step: int): void {
        if (targetOffset === offset)
            return;

        previousMonth = month;
        direction = step;
        offset = targetOffset;
        slide.restart();
    }

    NumberAnimation {
        id: slide
        target: calendar
        property: "progress"
        from: 0
        to: 1
        duration: calendar.direction === 0 ? 180 : 260
        easing.type: calendar.direction === 0 ? Easing.InOutQuad : Easing.OutCubic
        onFinished: calendar.showTarget(Math.sign(calendar.targetOffset - calendar.offset))
    }

    component CalendarButton: PanelButton {
        id: control
        background: Rectangle {
            radius: 7
            color: control.hovered || control.down ? "#333333" : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    CalendarButton {
        anchors.left: parent.left
        iconOnly: true
        text: "󰅁"
        Accessible.name: "Previous month"
        onClicked: calendar.navigate(-1)
    }

    CalendarButton {
        id: title
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(calendar.month, "MMMM yyyy")
        Accessible.name: "Return to current month"
        onClicked: calendar.navigate(0)
        contentItem: Text {
            text: title.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.family: "Inter"
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: "#eeeeee"
        }
    }

    CalendarButton {
        anchors.right: parent.right
        iconOnly: true
        text: "󰅂"
        Accessible.name: "Next month"
        onClicked: calendar.navigate(1)
    }

    Row {
        y: 46

        Repeater {
            model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

            Text {
                required property string modelData
                width: calendar.width / 7
                height: 32
                text: modelData
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: "Inter"
                font.pixelSize: 12
                color: "#999999"
            }
        }
    }

    component MonthDays: Grid {
        id: days
        required property date first
        columns: 7
        y: 78

        Repeater {
            model: 42

            Item {
                id: day
                required property int index
                readonly property date date: new Date(days.first.getFullYear(), days.first.getMonth(), index + 1 - days.first.getDay())
                readonly property bool current: date.toDateString() === calendar.today.toDateString()

                width: calendar.width / 7
                height: 44

                HoverHandler {
                    id: hover
                    enabled: !slide.running
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    radius: 16
                    color: day.current ? "#eeeeee" : "#333333"
                    opacity: {
                        if (day.current)
                            return hover.hovered ? 0.85 : 1;

                        return hover.hovered ? 1 : 0;
                    }

                    Behavior on opacity {
                        enabled: !slide.running
                        NumberAnimation {
                            duration: 100
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    font.family: "Inter"
                    font.pixelSize: 14
                    font.weight: day.current ? Font.DemiBold : Font.Normal
                    color: {
                        if (day.current)
                            return "#191919";

                        return day.date.getMonth() === days.first.getMonth() ? "#eeeeee" : "#777777";
                    }
                }
            }
        }
    }

    MonthDays {
        first: calendar.previousMonth
        visible: opacity > 0
        opacity: calendar.direction === 0 ? Math.max(0, 1 - 2 * calendar.progress) : 1 - calendar.progress
        x: -calendar.direction * calendar.width * calendar.progress
    }

    MonthDays {
        first: calendar.month
        opacity: calendar.direction === 0 ? Math.max(0, 2 * calendar.progress - 1) : calendar.progress
        x: calendar.direction * calendar.width * (1 - calendar.progress)
    }
}
