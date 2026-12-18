pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import Quickshell

BarPopup {
    id: trayMenu

    function showMenu(button: Item, menu: QsMenuHandle): void {
        pages.clear(StackView.Immediate);
        pages.push(page, {
            handle: menu
        }, StackView.Immediate);
        showAt(button);
    }

    onVisibleChanged: {
        if (!visible)
            pages.clear(StackView.Immediate);
    }

    body: StackView {
        id: pages
        width: 270
        height: Math.min(currentItem?.implicitHeight ?? 0, Math.floor(trayMenu.bar.screen.height * 0.6))
        clip: true
    }

    Component {
        id: page

        Item {
            id: list
            required property QsMenuHandle handle
            implicitHeight: rows.contentHeight + rows.y

            QsMenuOpener {
                id: entries
                menu: list.handle
                onMenuChanged: {
                    if (!menu)
                        trayMenu.open = false;
                }
            }

            PanelButton {
                id: back
                visible: pages.depth > 1
                width: parent.width
                text: "‹  Back"
                flat: true
                onClicked: pages.pop(StackView.Immediate)
            }

            ListView {
                id: rows
                y: back.visible ? back.height : 0
                width: parent.width
                height: parent.height - y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                model: entries.children

                delegate: Button {
                    id: row
                    required property QsMenuEntry modelData
                    readonly property bool separator: modelData.isSeparator
                    width: rows.width
                    height: separator ? 11 : 34
                    enabled: !separator && modelData.enabled
                    text: modelData.text.replace(/&&|&(?=\S)/g, match => match === "&&" ? "&" : "")
                    onClicked: {
                        if (modelData.hasChildren) {
                            pages.push(page, {
                                handle: modelData
                            }, StackView.Immediate);
                            return;
                        }

                        trayMenu.open = false;
                        modelData.triggered();
                    }

                    background: Rectangle {
                        radius: 7
                        color: row.hovered && row.enabled ? "#303030" : "transparent"
                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Rectangle {
                            visible: row.separator
                            anchors.centerIn: parent
                            width: parent.width - 18
                            height: 1
                            color: "#343434"
                        }
                    }

                    contentItem: Text {
                        visible: !row.separator
                        text: row.text
                        textFormat: Text.PlainText
                        leftPadding: 5
                        rightPadding: indicator.text ? 24 : 5
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        font.family: "Inter"
                        font.pixelSize: row.enabled ? 13 : 12
                        color: row.enabled ? "#eeeeee" : "#aaaaaa"

                        Text {
                            id: indicator
                            anchors.right: parent.right
                            anchors.rightMargin: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#eeeeee"
                            text: {
                                if (row.modelData.hasChildren)
                                    return "›";
                                if (row.modelData.checkState === Qt.Checked)
                                    return row.modelData.buttonType === QsMenuButtonType.RadioButton ? "●" : "✓";

                                return "";
                            }
                        }
                    }
                }
            }
        }
    }
}
