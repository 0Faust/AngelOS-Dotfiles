pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// Unified Control Center overlay (Mod+Ctrl+C, `angelos controlcenter`):
// quick tiles (elided, clipped), volume & brightness sliders, System Modes strip,
// mini media player, and 1-click hub launchers.
Scope {
    LazyLoader {
        active: ControlCenter.open

        PanelWindow {
            id: win
            readonly property int u: Theme.u
            readonly property bool nightOn: !!(Plugins.settingsOf("nightlight") || {}).on

            function toggleNightlight() {
                const cur = Plugins.settingsOf("nightlight") || {};
                Plugins.saveSettings("nightlight", Object.assign({}, cur, {
                    "on": !win.nightOn
                }));
            }
            function cycleProfile() {
                if (!Power.profilesAvailable)
                    return;
                const next = Power.profile === "power-saver" ? "balanced" : Power.profile === "balanced" ? "performance" : "power-saver";
                Power.setProfile(next);
            }

            screen: Shell.focusedScreen
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "angelos-controlcenter"
            WlrLayershell.layer: WlrLayer.Overlay
            // takes input: modal overlay, Esc or click outside closes it
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                id: backdrop
                anchors.fill: parent
                color: Qt.alpha("#000000", 0.35)
                MouseArea {
                    anchors.fill: parent
                    onClicked: ControlCenter.close()
                }
            }
            ParallelAnimation {
                running: true
                NumberAnimation {
                    target: backdrop
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Motion.ms(140)
                }
                NumberAnimation {
                    target: sheet
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Motion.ms(150)
                }
                NumberAnimation {
                    target: sheetSlide
                    property: "y"
                    from: win.u * 10
                    to: 0
                    duration: Motion.ms(160)
                    easing.type: Easing.OutCubic
                }
            }
            Shortcut {
                sequence: "Escape"
                onActivated: ControlCenter.close()
            }

            component Tile: Rectangle {
                id: t
                property string iconName: "sparkle"
                property string label: ""
                property string sub: ""
                property bool active: false
                signal triggered()
                height: win.u * 24
                clip: true
                color: active ? (Theme.relic ? Theme.faceAlt : Theme.accent) : (tMa.containsMouse ? Theme.faceAlt : Theme.face)
                border.width: 1
                border.color: active ? (Theme.relic ? Theme.relicGoldBright : Theme.accent) : Theme.edge

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: win.u * 3
                    anchors.rightMargin: win.u * 3
                    spacing: win.u * 3
                    PxIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: t.iconName
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - win.u * 14
                        PxText {
                            width: parent.width
                            elide: Text.ElideRight
                            font.bold: true
                            kind: "tiny"
                            color: t.active ? (Theme.relic ? Theme.relicGoldBright : Theme.desk) : Theme.text
                            text: t.label
                        }
                        PxText {
                            visible: t.sub !== ""
                            width: parent.width
                            elide: Text.ElideRight
                            kind: "tiny"
                            opacity: 0.8
                            color: t.active ? (Theme.relic ? Theme.text : Theme.desk) : Theme.textDim
                            text: t.sub
                        }
                    }
                }
                MouseArea {
                    id: tMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: t.triggered()
                }
            }

            PxBox {
                id: sheet
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: win.u * 6
                anchors.bottomMargin: win.u * 6 + (BarLayout.edge === "bottom" ? Theme.barHeight : 0)
                width: Math.min(parent.width - win.u * 12, win.u * 226)
                height: Math.min(parent.height - win.u * 20, col.implicitHeight + win.u * 12)
                prominent: Theme.relic
                shadow: true
                focus: true
                transform: Translate {
                    id: sheetSlide
                }

                Image {
                    visible: Theme.relic
                    anchors.fill: parent
                    source: visible ? Qt.resolvedUrl("../../assets/relic/sanctum_damask_64x64.png") : ""
                    fillMode: Image.Tile
                    opacity: 0.35
                    smooth: false
                    asynchronous: true
                }
                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: col
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: win.u * 5
                    spacing: win.u * 4

                    // Header
                    Item {
                        width: parent.width
                        height: Math.max(ccHeadL.implicitHeight, ccHeadR.implicitHeight)
                        Row {
                            id: ccHeadL
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.u * 3
                            PxIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "sliders"
                            }
                            PxText {
                                anchors.verticalCenter: parent.verticalCenter
                                font.bold: true
                                text: I18n.t("Центр управления", "Control Center")
                            }
                            PxText {
                                anchors.verticalCenter: parent.verticalCenter
                                kind: "tiny"
                                dim: true
                                text: Power.hasBattery ? ("·  " + Power.percent + "%" + (Power.charging ? " ⚡" : "")) : ""
                            }
                        }
                        Row {
                            id: ccHeadR
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: win.u * 2
                            PxButton {
                                compact: true
                                icon: "gear"
                                onClicked: {
                                    ControlCenter.close();
                                    Shell.openSettings("");
                                }
                            }
                            PxButton {
                                compact: true
                                icon: "close"
                                onClicked: ControlCenter.close()
                            }
                        }
                    }

                    // Quick toggle tiles (2x3 clipped grid)
                    Grid {
                        width: parent.width
                        columns: 3
                        spacing: win.u * 3
                        readonly property int tileW: Math.floor((width - win.u * 6) / 3)

                        Tile {
                            width: parent.tileW
                            iconName: Wifi.enabled ? "wifi" : "wifiOff"
                            active: Wifi.enabled
                            label: "Wi-Fi"
                            sub: Wifi.connected ? Wifi.connected.name : (Wifi.enabled ? I18n.t("вкл", "on") : I18n.t("выкл", "off"))
                            onTriggered: Wifi.setEnabled(!Wifi.enabled)
                        }
                        Tile {
                            width: parent.tileW
                            iconName: "bluetooth"
                            active: Bt.enabled
                            label: "Bluetooth"
                            sub: Bt.connectedDevices.length > 0 ? (Bt.connectedDevices.length + " " + I18n.t("подкл.", "conn.")) : (Bt.enabled ? I18n.t("вкл", "on") : I18n.t("выкл", "off"))
                            onTriggered: Bt.setEnabled(!Bt.enabled)
                        }
                        Tile {
                            width: parent.tileW
                            iconName: "bell"
                            active: Config.notifications.dnd
                            label: "DND"
                            sub: Config.notifications.dnd ? I18n.t("тихо", "quiet") : I18n.t("обычно", "normal")
                            onTriggered: Config.notifications.dnd = !Config.notifications.dnd
                        }
                        Tile {
                            width: parent.tileW
                            iconName: "moon"
                            active: win.nightOn
                            label: I18n.t("Ночь", "Night")
                            sub: win.nightOn ? I18n.t("тёплый", "warm") : I18n.t("выкл", "off")
                            onTriggered: win.toggleNightlight()
                        }
                        Tile {
                            width: parent.tileW
                            iconName: "coffee"
                            active: Awake.active
                            label: I18n.t("Не спать", "Awake")
                            sub: Awake.active ? I18n.t("активно", "active") : I18n.t("выкл", "off")
                            onTriggered: Awake.manual = !Awake.manual
                        }
                        Tile {
                            width: parent.tileW
                            iconName: "leaf"
                            active: Power.profile !== "balanced"
                            label: I18n.t("Питание", "Power")
                            sub: Power.profile === "performance" ? I18n.t("Макс", "Max") : Power.profile === "power-saver" ? I18n.t("Эконом", "Saver") : I18n.t("Баланс", "Balanced")
                            onTriggered: win.cycleProfile()
                        }
                    }

                    // Volume & Brightness sliders
                    PxBox {
                        width: parent.width
                        height: slidersCol.implicitHeight + win.u * 6
                        sunken: true
                        Column {
                            id: slidersCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: win.u * 3
                            spacing: win.u * 3

                            Row {
                                width: parent.width
                                spacing: win.u * 3
                                PxButton {
                                    anchors.verticalCenter: parent.verticalCenter
                                    compact: true
                                    flat: true
                                    icon: Audio.muted ? "speakerMute" : "speaker"
                                    onClicked: Audio.toggleMute()
                                }
                                PxSlider {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - win.u * 22
                                    from: 0
                                    to: 1
                                    stepSize: 0.02
                                    value: Audio.volume
                                    valueScale: 100
                                    suffix: "%"
                                    onMoved: v => Audio.setVolume(v)
                                }
                            }
                            Row {
                                visible: Backlight.available
                                width: parent.width
                                spacing: win.u * 3
                                PxIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "sun"
                                }
                                PxSlider {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - win.u * 22
                                    from: 0.05
                                    to: 1
                                    stepSize: 0.02
                                    value: Backlight.level
                                    valueScale: 100
                                    suffix: "%"
                                    onMoved: v => Backlight.set(v)
                                }
                            }
                        }
                    }

                    // System Modes strip
                    Column {
                        width: parent.width
                        spacing: win.u * 2
                        PxText {
                            kind: "tiny"
                            dim: true
                            text: I18n.t("Режимы системы", "System Modes")
                        }
                        Flow {
                            width: parent.width
                            spacing: win.u * 2
                            Repeater {
                                model: Modes.all.slice(0, 6)
                                PxButton {
                                    required property var modelData
                                    compact: true
                                    icon: modelData.icon || "sparkle"
                                    text: modelData.name
                                    checked: Modes.activeId === modelData.id
                                    onClicked: Modes.apply(modelData.id)
                                }
                            }
                        }
                    }

                    // Mini Media Player (only when a player is active)
                    PxBox {
                        visible: !!Lyrics.player && Lyrics.title !== ""
                        width: parent.width
                        height: mediaRow.implicitHeight + win.u * 6
                        sunken: true
                        Row {
                            id: mediaRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: win.u * 3
                            spacing: win.u * 3
                            PxIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "music"
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - win.u * 58
                                PxText {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    font.bold: true
                                    text: Lyrics.title || ""
                                }
                                PxText {
                                    visible: Lyrics.artist !== ""
                                    width: parent.width
                                    elide: Text.ElideRight
                                    kind: "tiny"
                                    dim: true
                                    text: Lyrics.artist || ""
                                }
                            }
                            PxButton {
                                compact: true
                                icon: "arrowLeft"
                                onClicked: if (Lyrics.player)
                                    Lyrics.player.previous()
                            }
                            PxButton {
                                compact: true
                                icon: Lyrics.playing ? "pause" : "play"
                                onClicked: if (Lyrics.player)
                                    Lyrics.player.togglePlaying()
                            }
                            PxButton {
                                compact: true
                                icon: "arrowRight"
                                onClicked: if (Lyrics.player)
                                    Lyrics.player.next()
                            }
                        }
                    }

                    // Quick Hub Launchers
                    Flow {
                        width: parent.width
                        spacing: win.u * 2
                        PxButton {
                            compact: true
                            icon: "bot"
                            text: I18n.t("Центр ИИ", "AI Hub")
                            onClicked: {
                                ControlCenter.close();
                                AiHub.show();
                            }
                        }
                        PxButton {
                            compact: true
                            icon: "layers"
                            text: I18n.t("Проекты", "Projects")
                            onClicked: {
                                ControlCenter.close();
                                ProjectsHub.show();
                            }
                        }
                        PxButton {
                            compact: true
                            icon: "palette"
                            text: I18n.t("Студия тем", "Theme Studio")
                            onClicked: {
                                ControlCenter.close();
                                ThemeStudio.show();
                            }
                        }
                        PxButton {
                            compact: true
                            icon: "image"
                            text: I18n.t("Обои", "Wallpapers")
                            onClicked: {
                                ControlCenter.close();
                                WallPicker.show("");
                            }
                        }
                    }
                }
            }

            RightClickGuard {}
        }
    }
}
