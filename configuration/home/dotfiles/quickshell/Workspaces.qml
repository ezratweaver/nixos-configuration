pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: strip

    required property ShellScreen screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.monitor === monitor && w.id > 0)
    readonly property var numbers: {
        const ids = new Set(persistent);
        for (const workspace of workspaces)
            ids.add(workspace.id);

        return Array.from(ids).sort((a, b) => a - b);
    }
    readonly property int selected: numbers.indexOf(monitor?.activeWorkspace?.id)
    property var persistent: []

    readonly property int slotWidth: 32
    implicitWidth: row.width
    implicitHeight: row.height

    Process {
        id: rules
        running: true
        command: ["hyprctl", "workspacerules", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const assigned = [];
                for (const rule of JSON.parse(text)) {
                    const id = Number(rule.workspaceString);
                    if (rule.monitor === strip.screen.name && id > 0)
                        assigned.push(id);
                }

                strip.persistent = assigned.length ? assigned : [1, 2, 3, 4, 5];
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                rules.running = true;
        }
    }

    Row {
        id: row

        Repeater {
            model: strip.numbers

            Rectangle {
                id: slot
                required property int modelData
                readonly property bool occupied: strip.workspaces.some(w => w.id === modelData && w.toplevels.values.length > 0)
                width: strip.slotWidth
                height: 30
                radius: 6
                color: hover.hovered ? "#1affffff" : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                HoverHandler {
                    id: hover
                }
                TapHandler {
                    onTapped: Hyprland.dispatch("workspace " + slot.modelData)
                }

                Text {
                    anchors.centerIn: parent
                    text: slot.modelData
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 17
                    color: slot.occupied ? "#eeeeee" : "#888888"
                }
            }
        }
    }

    Rectangle {
        visible: strip.selected >= 0
        x: strip.selected * strip.slotWidth + (strip.slotWidth - width) / 2
        y: 28
        width: 14
        height: 2
        radius: 1
        color: "#eeeeee"

        Behavior on x {
            enabled: strip.selected >= 0
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }
}
