pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// Quick skin switcher overlay (Mod+Ctrl+T, `angelos skinpicker`): switch between
// Relic, Serpantinum, Classic, Golden Gate, Win10, Windose, and Stream with arrow
// keys + Enter or a single click, without opening Settings.
Scope {
    LazyLoader {
        active: Shell.skinPickerOpen

        PanelWindow {
            id: win
            readonly property int u: Theme.u
            readonly property var skins: ["relic", "serp", "classic", "goldengate", "win10", "windose", "stream"]
            property int cursor: Math.max(0, skins.indexOf(Config.settingsUi.skin || "classic"))

            function pick(id) {
                GoldenGate.setSkin(id);
                Config.settingsUi.skinChosen = true;
                Shell.skinPickerOpen = false;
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
            WlrLayershell.namespace: "angelos-skinpicker"
            WlrLayershell.layer: WlrLayer.Overlay
            // takes input: the skin switcher — arrows and Enter pick a skin, Esc or a click outside closes it
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha("#000000", 0.5)
                MouseArea {
                    anchors.fill: parent
                    onClicked: Shell.skinPickerOpen = false
                }
            }

            Shortcut {
                sequence: "Escape"
                onActivated: Shell.skinPickerOpen = false
            }
            Shortcut {
                sequences: ["Return", "Enter"]
                onActivated: win.pick(win.skins[win.cursor])
            }
            Shortcut {
                sequence: "Left"
                onActivated: win.cursor = (win.cursor + win.skins.length - 1) % win.skins.length
            }
            Shortcut {
                sequence: "Right"
                onActivated: win.cursor = (win.cursor + 1) % win.skins.length
            }
            Shortcut {
                sequence: "Up"
                onActivated: win.cursor = (win.cursor + win.skins.length - 4) % win.skins.length
            }
            Shortcut {
                sequence: "Down"
                onActivated: win.cursor = (win.cursor + 4) % win.skins.length
            }

            PxBox {
                id: sheet
                anchors.centerIn: parent
                width: Math.min(parent.width - win.u * 20, grid.implicitWidth + win.u * 12)
                height: Math.min(parent.height - win.u * 20, head.height + grid.implicitHeight + win.u * 16)
                prominent: Theme.relic
                shadow: true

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

                Item {
                    id: head
                    x: win.u * 6
                    y: win.u * 5
                    width: parent.width - win.u * 12
                    height: Math.max(titleRow.implicitHeight, closeBtn.height)
                    Row {
                        id: titleRow
                        anchors.left: parent.left
                        anchors.right: modeBtn.left
                        anchors.rightMargin: win.u * 3
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: win.u * 2
                        clip: true
                        PxIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "sparkle"
                            pixel: Math.max(1, Math.round(win.u / 2))
                        }
                        PxText {
                            anchors.verticalCenter: parent.verticalCenter
                            kind: "title"
                            color: Theme.relic ? Theme.relicGold : Theme.text
                            text: I18n.t("Быстрая смена скина", "Quick skin switcher")
                        }
                        PxText {
                            anchors.verticalCenter: parent.verticalCenter
                            kind: "tiny"
                            dim: true
                            elide: Text.ElideRight
                            text: I18n.t("←→ и Enter · Esc — закрыть", "←→ & Enter · Esc closes")
                        }
                    }
                    PxButton {
                        id: modeBtn
                        anchors.right: closeBtn.left
                        anchors.rightMargin: win.u * 2
                        anchors.verticalCenter: parent.verticalCenter
                        compact: true
                        icon: Theme.dark ? "sun" : "moon"
                        text: Theme.dark ? I18n.t("Светлая", "Light") : I18n.t("Тёмная", "Dark")
                        onClicked: Config.appearance.mode = Theme.dark ? "light" : "dark"
                    }
                    PxButton {
                        id: closeBtn
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        compact: true
                        icon: "close"
                        onClicked: Shell.skinPickerOpen = false
                    }
                }

                Grid {
                    id: grid
                    x: win.u * 6
                    anchors.top: head.bottom
                    anchors.topMargin: win.u * 5
                    columns: 4
                    spacing: win.u * 4
                    Repeater {
                        model: win.skins
                        Item {
                            id: cell
                            required property string modelData
                            required property int index
                            readonly property bool focused: index === win.cursor
                            width: card.implicitWidth
                            height: card.implicitHeight
                            SettingsSkinCard {
                                id: card
                                anchors.fill: parent
                                skin: cell.modelData
                                onPicked: Shell.skinPickerOpen = false
                            }
                            Rectangle {
                                visible: cell.focused
                                anchors.fill: parent
                                color: "transparent"
                                border.width: win.u * 2
                                border.color: Theme.relic ? Theme.relicGold : Theme.accent
                            }
                        }
                    }
                }
            }
            RightClickGuard {}
        }
    }
}
