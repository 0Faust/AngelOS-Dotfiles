pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config

// Unified Control Center (Mod+Shift+C, `angelos controlcenter`): one fast panel
// for quick toggles, volume/brightness sliders, system modes, media, and hubs.
Singleton {
    id: root

    property bool open: false

    function toggle() {
        if (open)
            close();
        else
            show();
    }
    function show() {
        if (Shell.locked || Shell.setupLocked)
            return;
        open = true;
    }
    function close() {
        open = false;
    }
}
