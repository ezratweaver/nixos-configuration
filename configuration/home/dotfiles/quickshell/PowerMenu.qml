pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Services.UPower

BarPopup {
    id: profiles

    motion: MenuMotion {
        open: profiles.open
    }

    body: Column {
        width: 210
        spacing: 4

        Repeater {
            model: [
                {
                    profile: PowerProfile.PowerSaver,
                    name: "Power saver",
                    icon: "M5 18C0 7 14 8 20 3c1 13-5 20-15 15Zm-2 3L15 10"
                },
                {
                    profile: PowerProfile.Balanced,
                    name: "Balanced",
                    icon: "M3 17a10 10 0 1 1 18 0M12 14l4-5M6 17h12"
                },
                {
                    profile: PowerProfile.Performance,
                    name: "Performance",
                    icon: "M5 13l7-7 7 7M5 20l7-7 7 7"
                }
            ]

            Button {
                id: option
                required property var modelData
                readonly property bool current: modelData.profile === PowerProfiles.profile
                visible: modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                width: parent.width
                height: 38
                text: modelData.name
                Accessible.checked: current

                onClicked: {
                    PowerProfiles.profile = modelData.profile;
                    profiles.open = false;
                }

                background: Rectangle {
                    color: option.current ? "#303030" : "#242424"
                    opacity: option.current || option.hovered ? 1 : 0
                    radius: 7
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }

                contentItem: Text {
                    text: option.text
                    leftPadding: 34
                    color: "#eeeeee"
                    font.family: "Inter"
                    font.pixelSize: 13
                    verticalAlignment: Text.AlignVCenter

                    Image {
                        anchors.left: parent.left
                        anchors.leftMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        sourceSize: Qt.size(17, 17)
                        width: 17
                        height: 17
                        source: "data:image/svg+xml," + encodeURIComponent(`
                            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"
                                 fill="none" stroke="#cccccc" stroke-width="1.7"
                                 stroke-linecap="round" stroke-linejoin="round">
                                <path d="${option.modelData.icon}"/>
                            </svg>`)
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        visible: option.current
                        text: "✓"
                        color: "#eeeeee"
                    }
                }
            }
        }
    }
}
