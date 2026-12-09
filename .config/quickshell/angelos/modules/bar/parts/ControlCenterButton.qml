import QtQuick
import qs.config
import qs.services
import qs.widgets

// Quick launcher for the unified Control Center overlay (Mod+Ctrl+C).
// Left click: toggle Control Center. Right click: toggle System Modes switcher.
PxButton {
    id: root
    Accessible.name: I18n.t("Центр управления", "Control Center")
    Accessible.description: ControlCenter.open ? I18n.t("открыт", "open") : I18n.t("закрыт", "closed")

    readonly property bool barOpen: ControlCenter.open
    readonly property string barTip: I18n.t("Центр управления (ПКМ — режимы)", "Control Center (right-click: modes)")

    compact: true
    flat: true
    checked: ControlCenter.open
    icon: "sliders"
    onClicked: ControlCenter.toggle()
    onRightClicked: Modes.toggle()
}
