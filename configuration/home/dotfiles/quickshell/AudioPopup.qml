pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

BarPopup {
    id: popup
    readonly property int maxPageHeight: Math.ceil(bar.screen.height * 0.6)

    motion: MenuMotion {
        open: popup.open
    }

    readonly property var nodes: visible ? Pipewire.nodes.values.filter(n => n.audio) : []
    readonly property var devices: nodes.filter(n => !n.isStream)
    readonly property var streams: nodes.filter(n => n.isStream && n.ready && n.properties["media.category"] !== "Monitor")
    property var cards: []
    property var targets: []
    property string failure
    readonly property string deviceIds: devices.map(n => n.id).join(",")

    PwObjectTracker {
        objects: popup.nodes
    }

    function showAudio(button: Item, mixer: bool): void {
        pages.clear(StackView.Immediate);
        pages.push(home, StackView.Immediate);
        if (mixer)
            pages.push(apps, StackView.Immediate);
        failure = "";
        showAt(button);
        refresh.stop();
        snapshot.running = true;
    }

    function back(): void {
        failure = "";
        if (pages.depth > 1)
            pages.pop();
        else
            open = false;
    }

    onVisibleChanged: {
        if (!visible)
            pages.clear(StackView.Immediate);
    }

    function port(node) {
        const card = cards.find(c => c.id == node?.properties["device.id"]);
        return card?.params.Route?.find(r => r.device == node.properties["card.profile.device"]);
    }

    function name(node) {
        if (!node)
            return "";

        if (node.isStream)
            return node.properties["application.name"] || node.description || node.name;

        if (node.properties["device.api"] === "alsa")
            return port(node)?.description || node.nickname || node.description;

        return node.description || node.name;
    }

    function icon(node) {
        if (node?.properties["device.api"] === "bluez5")
            return "󰂯";
        if (!node?.isSink)
            return "󰍬";
        if (node.name.includes("hdmi"))
            return "󰍹";

        return "󰕾";
    }

    function describeCard(device) {
        const props = device.info.props;
        const params = device.info.params;
        const routes = params.EnumRoute ?? [];
        const display = routes.length > 0 && routes.every(r => r.name.startsWith("hdmi-"));
        const builtIn = props["device.bus"] === "pci" && routes.some(r => r.name.startsWith("analog-"));
        let name = props["device.description"] || props["device.name"];
        let glyph = "󰓃";
        let connection = "";

        if (display) {
            const route = params.Route?.[0];
            const info = route?.info ?? [];
            const product = info.indexOf("device.product.name");
            name = product >= 0 ? info[product + 1] : "Monitor";
            glyph = "󰍹";
            connection = route?.description.replace("HDMI / DisplayPort", "HDMI") ?? "";
        } else if (builtIn) {
            name = "Built-in audio";
            glyph = "󰌢";
        } else if (props["device.api"] === "bluez5") {
            glyph = "󰂯";
        }

        return {
            id: device.id,
            name,
            glyph,
            connection,
            builtIn,
            params
        };
    }

    function profileName(profile) {
        const description = profile.description || profile.name;
        const codec = description.match(/A2DP Sink, codec ([^)]+)/);
        if (codec)
            return codec[1].replace("SBC-XQ", "SBC XQ");

        switch (profile.name) {
        case "output:analog-stereo+input:analog-stereo":
            return "Stereo + microphone";
        case "output:analog-stereo":
            return "Stereo only";
        case "output:analog-surround-40+input:analog-stereo":
            return "Surround 4.0 + microphone";
        case "output:analog-surround-40":
            return "Surround 4.0 only";
        case "input:analog-stereo":
            return "Microphone only";
        }

        return description.replace(/^Digital Stereo \((HDMI \d+)\) Output$/, "Stereo · $1");
    }

    function linkedDevice(stream) {
        const link = Pipewire.linkGroups.values.find(l => l.source === stream || l.target === stream);
        return stream?.isSink ? link?.target : link?.source;
    }

    onDeviceIdsChanged: {
        if (open)
            refresh.restart();
    }

    Timer {
        id: refresh
        interval: 120
        onTriggered: snapshot.running = popup.open
    }

    Process {
        id: snapshot
        property bool failed: false
        command: ["pw-dump"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;

                const graph = JSON.parse(text);
                const devices = graph.filter(o => o.type === "PipeWire:Interface:Device" && o.info.props["media.class"] === "Audio/Device");
                popup.cards = devices.map(o => popup.describeCard(o));
                popup.targets = graph.find(o => o.props?.["metadata.name"] === "default")?.metadata ?? [];
            }
        }
        onExited: code => {
            failed = code !== 0;
            if (failed)
                popup.failure = "Could not read audio devices";
        }
    }

    Process {
        id: change
        onExited: code => {
            if (!popup.open)
                return;

            if (code === 0) {
                popup.back();
                refresh.restart();
            } else {
                popup.failure = "Could not apply audio settings";
            }
        }
    }

    function apply(command) {
        failure = "";
        change.command = command;
        change.running = true;
    }

    component AudioPage: Column {
        id: page
        property string title
        default property alias content: rows.data

        children: [
            Entry {
                visible: page.title.length > 0
                glyph: ""
                text: page.title
                onClicked: popup.back()
            },
            Divider {
                visible: page.title.length > 0
            },
            Flickable {
                width: page.width
                height: Math.min(contentHeight, popup.maxPageHeight)
                contentWidth: width
                contentHeight: rows.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}

                Column {
                    id: rows
                    width: page.width
                }
            }
        ]
    }

    component Divider: Item {
        width: parent.width
        height: 12
        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 18
            height: 1
            color: "#353535"
        }
    }

    component Entry: Button {
        id: entry

        property alias iconSlot: iconSlot
        property bool muteButton: false
        property bool muteActive: false
        property string glyph
        property string detail
        property bool next: false
        property bool selected: false
        property bool label: false
        property url iconSource
        ToolTip.visible: hovered && !muteActive && (caption.truncated || detail.truncated)
        ToolTip.delay: 450
        ToolTip.text: detail.visible ? text + " · " + detail.text : text

        width: parent.width
        height: 37
        enabled: !label || muteButton
        focusPolicy: label ? Qt.NoFocus : Qt.StrongFocus
        opacity: enabled || label ? 1 : 0.48
        Accessible.checked: selected

        background: Rectangle {
            radius: 7
            color: {
                if (entry.selected)
                    return "#303030";

                if (entry.muteActive || entry.label)
                    return "transparent";

                return entry.hovered || entry.down ? "#242424" : "transparent";
            }
            border.color: entry.visualFocus ? "#eeeeee" : "transparent"
        }

        contentItem: Row {
            spacing: 9
            leftPadding: 5

            Item {
                id: iconSlot
                width: 17
                height: parent.height
                visible: entry.glyph.length > 0 || image.status === Image.Ready || entry.muteButton

                Text {
                    anchors.centerIn: parent
                    text: entry.glyph
                    visible: !image.visible
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 16
                    color: "#cccccc"
                }

                Image {
                    id: image
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    fillMode: Image.PreserveAspectFit
                    source: entry.iconSource
                    visible: status === Image.Ready
                    sourceSize: Qt.size(17, 17)
                }
            }

            Text {
                id: caption
                width: entry.width - 52 - (detail.visible ? detail.width + 9 : 0) - (mark.visible ? 20 : 0)
                anchors.verticalCenter: parent.verticalCenter
                text: entry.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "#eeeeee"
                font.family: "Inter"
                font.pixelSize: 13
            }

            Text {
                id: detail
                visible: text.length > 0
                width: Math.min(145, implicitWidth)
                anchors.verticalCenter: parent.verticalCenter
                text: entry.detail
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "#aaaaaa"
                font.family: "Inter"
                font.pixelSize: 12
            }

            Text {
                id: mark
                visible: entry.next || entry.selected
                anchors.verticalCenter: parent.verticalCenter
                text: entry.selected ? "✓" : ""
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 14
                color: "#cccccc"
            }
        }
    }

    // Reserve space for the header, divider and status row while the panel animates.
    windowBodyHeight: maxPageHeight + 37 + 12 + 37
    mask: Region {
        y: 4
        width: popup.width
        height: Math.ceil(popup.body.height) + popup.padding * 2
    }

    body: Column {
        width: 336
        height: implicitHeight
        clip: true

        Behavior on height {
            enabled: popup.open && !popup.motion.running
            NumberAnimation {
                duration: 120
                easing.type: Easing.InOutSine
            }
        }

        focus: true
        Keys.onEscapePressed: popup.back()

        Entry {
            visible: !Pipewire.ready
            label: true
            text: "Connecting to PipeWire…"
        }

        StackView {
            id: pages
            width: parent.width
            height: currentItem?.implicitHeight ?? 0
            visible: Pipewire.ready
            enabled: !change.running

            pushEnter: null
            pushExit: null
            popEnter: null
            popExit: null
        }

        Entry {
            visible: popup.failure.length > 0 || change.running
            text: change.running ? "Switching…" : popup.failure
            label: change.running || !snapshot.failed
            detail: label ? "" : "Retry"
            onClicked: {
                popup.failure = "";
                snapshot.running = true;
            }
        }
    }

    Component {
        id: home
        AudioPage {
            Repeater {
                model: [true, false]
                Column {
                    id: mainDevice
                    required property bool modelData
                    readonly property PwNode node: modelData ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
                    width: parent.width

                    Entry {
                        id: deviceName
                        muteButton: true
                        muteActive: volume.muteActive
                        height: 30
                        glyph: {
                            if (mainDevice.node)
                                return "";

                            return mainDevice.modelData ? "󰕾" : "󰍬";
                        }
                        text: {
                            if (mainDevice.node)
                                return popup.name(mainDevice.node);

                            return mainDevice.modelData ? "No output device" : "No input device";
                        }
                        next: true
                        onClicked: pages.push(choose, {
                            output: mainDevice.modelData
                        })
                    }

                    AudioSlider {
                        id: volume
                        visible: !!node
                        node: mainDevice.node
                        muteSlot: deviceName.iconSlot
                    }

                    Divider {}
                }
            }

            Entry {
                iconSource: "mixer.svg"
                text: "App mixer"
                next: true
                onClicked: pages.push(apps)
            }

            Entry {
                glyph: "󰓃"
                text: "Devices"
                next: true
                onClicked: pages.push(hardware)
            }
        }
    }

    Component {
        id: apps
        AudioPage {
            title: "App mixer"

            Entry {
                visible: popup.streams.length === 0
                text: "No active apps"
                label: true
            }

            Repeater {
                model: [true, false]

                Column {
                    id: group
                    required property bool modelData
                    width: parent.width

                    Divider {
                        visible: !group.modelData && rows.count > 0 && popup.streams.some(n => n.isSink)
                    }

                    Repeater {
                        id: rows
                        model: popup.streams.filter(n => n.isSink === group.modelData)

                        Column {
                            id: app
                            required property int index
                            required property PwNode modelData
                            readonly property string streamName: popup.name(modelData)
                            readonly property DesktopEntry desktop: {
                                const id = modelData?.properties["application.id"] || streamName;
                                const entry = DesktopEntries.heuristicLookup(id);
                                if (entry?.icon)
                                    return entry;

                                const name = streamName.toLowerCase().replace(/[()]/g, "");
                                return DesktopEntries.applications.values.find(e => e.name.toLowerCase().replace(/[()]/g, "") === name) ?? entry;
                            }
                            width: parent.width

                            Divider {
                                visible: app.index > 0
                            }

                            Entry {
                                glyph: popup.icon(app.modelData)
                                height: 30
                                iconSource: {
                                    const icon = app.desktop?.icon || app.modelData?.properties["application.icon-name"];
                                    return Quickshell.iconPath(icon || app.streamName.toLowerCase(), true);
                                }
                                text: app.desktop?.name || app.streamName
                                detail: popup.name(popup.linkedDevice(app.modelData))
                                next: true
                                onClicked: pages.push(choose, {
                                    output: group.modelData,
                                    streamSerial: app.modelData.properties["object.serial"],
                                    title: text
                                })
                            }

                            AudioSlider {
                                node: app.modelData
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: choose
        AudioPage {
            id: picker
            required property bool output
            property string streamSerial
            readonly property var stream: popup.streams.find(n => n.properties["object.serial"] === streamSerial)
            title: output ? "Output" : "Input"
            readonly property bool routing: streamSerial.length > 0
            readonly property PwNode current: output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
            readonly property var target: popup.targets.find(m => m.subject === stream?.id && m.key === "target.object")?.value
            readonly property bool follows: target === undefined || target == -1

            Entry {
                visible: picker.routing && !picker.stream
                label: true
                text: picker.output ? "Playback ended" : "Recording ended"
            }

            function select(node) {
                if (routing && !stream)
                    return;

                if (routing) {
                    const serial = node?.properties["object.serial"] ?? "-1";
                    popup.apply(["pw-metadata", "--", String(stream.id), "target.object", serial, "Spa:Id"]);
                    return;
                }

                if (output)
                    Pipewire.preferredDefaultAudioSink = node;
                else
                    Pipewire.preferredDefaultAudioSource = node;
                popup.back();
            }

            Entry {
                visible: picker.routing && !!picker.stream
                iconSource: "follow.svg"
                text: picker.output ? "Follow output" : "Follow input"
                detail: popup.name(picker.current)
                selected: picker.follows
                onClicked: picker.select(null)
            }

            Repeater {
                model: picker.routing && !picker.stream ? [] : popup.devices.filter(n => n.isSink === picker.output)
                Entry {
                    required property PwNode modelData
                    glyph: popup.icon(modelData)
                    text: popup.name(modelData)
                    selected: picker.routing ? picker.target == modelData.properties["object.serial"] : picker.current === modelData
                    detail: {
                        if (modelData.audio.muted)
                            return "Muted";

                        return picker.routing ? "" : Math.round(modelData.audio.volume * 100) + "%";
                    }
                    onClicked: picker.select(modelData)
                }
            }

            Divider {}
            Entry {
                glyph: "󰓃"
                text: "Devices"
                next: true
                onClicked: pages.push(hardware)
            }
        }
    }

    Component {
        id: hardware
        AudioPage {
            title: "Devices"

            Entry {
                visible: popup.cards.length === 0
                text: snapshot.running ? "Connecting…" : "No audio devices"
                label: true
            }

            Repeater {
                model: popup.cards
                Entry {
                    required property var modelData
                    text: modelData.name
                    glyph: modelData.glyph
                    detail: {
                        const output = Pipewire.defaultAudioSink?.properties["device.id"] == modelData.id;
                        const input = Pipewire.defaultAudioSource?.properties["device.id"] == modelData.id;
                        if (output && input)
                            return "Default input and output";
                        if (output)
                            return "Default output";
                        if (input)
                            return "Default input";
                        if (modelData.params.Profile?.[0]?.name === "off")
                            return "Off";

                        return modelData.connection;
                    }
                    next: true
                    onClicked: pages.push(device, {
                        cardId: modelData.id,
                        title: text
                    })
                }
            }
        }
    }

    Component {
        id: device
        AudioPage {
            id: settings
            required property int cardId
            readonly property var card: popup.cards.find(c => c.id === cardId)

            Entry {
                visible: !settings.card
                text: "Device disconnected"
                label: true
            }

            Repeater {
                id: endpoints
                model: popup.devices.filter(n => n.properties["device.id"] == settings.cardId).sort((a, b) => b.isSink - a.isSink)

                Column {
                    id: endpoint
                    required property int index
                    required property PwNode modelData
                    readonly property var channelMap: modelData.audio?.channels ?? []
                    readonly property bool stereo: {
                        if (!modelData.isSink || channelMap.length !== 2)
                            return false;

                        return channelMap[0] === PwAudioChannel.FrontLeft && channelMap[1] === PwAudioChannel.FrontRight;
                    }
                    width: parent.width

                    Divider {
                        visible: endpoint.index > 0
                    }

                    Entry {
                        id: volumeLabel
                        label: true
                        muteButton: true
                        height: 30
                        text: {
                            if (settings.card?.builtIn || endpoints.count > 1)
                                return popup.name(endpoint.modelData);

                            return "Volume";
                        }
                    }

                    AudioSlider {
                        node: endpoint.modelData
                        muteSlot: volumeLabel.iconSlot
                    }

                    Entry {
                        visible: endpoint.stereo
                        label: true
                        iconSource: "balance.svg"
                        height: 30
                        text: "Balance"
                    }

                    AudioSlider {
                        node: endpoint.modelData
                        visible: endpoint.stereo
                        balance: true
                    }

                    Entry {
                        visible: endpoint.channelMap.length > 2
                        glyph: "󰒓"
                        text: "Channels"
                        next: true
                        onClicked: pages.push(channels, {
                            node: endpoint.modelData
                        })
                    }
                }
            }

            Divider {
                visible: endpoints.count > 0
            }

            Entry {
                visible: !!settings.card
                iconSource: "mixer.svg"
                text: "Advanced"
                detail: settings.card?.params.Profile?.[0]?.name === "off" ? "Off" : ""
                next: true
                onClicked: pages.push(options, {
                    cardId: settings.cardId,
                    title: settings.title + " · Advanced"
                })
            }
        }
    }

    Component {
        id: options
        AudioPage {
            id: choices
            required property int cardId
            property int portId: -1
            readonly property var node: popup.devices.find(n => n.id === portId)
            readonly property var card: popup.cards.find(c => c.id === cardId)
            readonly property var params: card?.params
            readonly property bool disconnected: !params || (portId >= 0 && !node)

            function ports(node) {
                const index = Number(node.properties["card.profile.device"]);
                return params.EnumRoute?.filter(r => r.devices?.includes(index)) ?? [];
            }

            Entry {
                visible: choices.disconnected
                label: true
                text: "Device disconnected"
            }

            Repeater {
                id: portRows
                model: {
                    if (choices.disconnected || choices.node)
                        return [];

                    return popup.devices.filter(n => n.properties["device.id"] == choices.cardId && choices.ports(n).length > 1);
                }

                Entry {
                    required property PwNode modelData
                    glyph: popup.icon(modelData)
                    text: modelData.isSink ? "Output" : "Input"
                    detail: popup.name(modelData)
                    next: true
                    onClicked: pages.push(options, {
                        cardId: choices.cardId,
                        portId: modelData.id,
                        title: text
                    })
                }
            }

            Divider {
                visible: portRows.count > 0
            }

            Repeater {
                model: {
                    if (choices.disconnected)
                        return [];
                    if (choices.node)
                        return choices.ports(choices.node);

                    const profiles = choices.params.EnumProfile ?? [];
                    return profiles.filter(p => p.available !== "no" && p.name !== "off");
                }

                Entry {
                    required property var modelData
                    glyph: choices.node ? popup.icon(choices.node) : choices.card.glyph
                    text: choices.node ? modelData.description : popup.profileName(modelData)
                    enabled: modelData.available !== "no"
                    detail: enabled ? "" : "Unplugged"
                    selected: {
                        if (choices.node)
                            return popup.port(choices.node)?.index === modelData.index;

                        return choices.params.Profile?.[0]?.index === modelData.index;
                    }
                    onClicked: {
                        if (choices.node)
                            popup.apply(["wpctl", "set-route", String(choices.node.id), String(modelData.index)]);
                        else
                            popup.apply(["wpctl", "set-profile", String(choices.cardId), String(modelData.index)]);
                    }
                }
            }

            Divider {
                visible: off.visible
            }

            Entry {
                id: off
                readonly property var profile: choices.params?.EnumProfile?.find(p => p.name === "off")
                visible: choices.portId < 0 && !!profile
                glyph: "󰐥"
                text: "Off"
                selected: choices.params?.Profile?.[0]?.name === "off"
                onClicked: popup.apply(["wpctl", "set-profile", String(choices.cardId), String(profile.index)])
            }
        }
    }

    Component {
        id: channels
        AudioPage {
            id: levels
            required property PwNode node
            title: "Channels"
            property bool linked: false

            Entry {
                visible: !levels.node
                label: true
                text: "Device disconnected"
            }

            Entry {
                visible: !!levels.node
                text: "Link channels"
                glyph: levels.linked ? "󰌾" : "󰌿"
                selected: levels.linked
                onClicked: levels.linked = !levels.linked
            }

            Divider {}

            AudioSlider {
                node: levels.node
                visible: levels.linked && !!levels.node
            }

            Repeater {
                model: levels.linked ? [] : levels.node?.audio?.channels ?? []
                Column {
                    required property int index
                    required property int modelData
                    width: parent.width

                    Entry {
                        label: true
                        text: PwAudioChannel.toString(parent.modelData)
                    }

                    AudioSlider {
                        node: levels.node
                        channel: parent.index
                    }
                }
            }
        }
    }
}
