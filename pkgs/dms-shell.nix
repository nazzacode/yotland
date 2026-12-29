# Dux 1.6.2 (DankMaterialShell until 2.0), patched: grouped pills, stats pill, glass, glass-level OSD, neutral icons.
# QML is embedded in the Go binary at build → patch ../quickshell before the stock preBuild.
{ dms-shell }:
dms-shell.overrideAttrs (o: {
  preBuild = ''
    chmod -R u+w ../quickshell ../dank-qml-common
    # cpu pill also shows memory + temperature, dot-separated (one stats pill; memUsage/cpuTemp widgets dropped)
    patch -d .. -p1 < ${./patches/dms-stats-pill.patch}
    # adjacent bar widgets with the same settings "group" join into one pill (seam: "sep" dot|none)
    patch -d .. -p1 < ${./patches/dms-pill-groups.patch}
    # clock date·time dot; workspaces W2: no fill for occupied, bright/dim labels, dot under occupied
    patch -d .. -p1 < ${./patches/dms-bar-tweaks.patch}
    # glass: bar text alpha follows bin/glass-level (widgetTextAlpha); 1px top highlight on pills (after pill-groups)
    patch -d .. -p1 < ${./patches/dms-glass.patch}
    # glass level OSD (like brightness/volume), shown when ~/.local/state/yotland/glass-level changes
    patch -d .. -p1 < ${./patches/dms-glass-osd.patch}
    substituteInPlace ../quickshell/Modules/DankBar/Widgets/ControlCenterButton.qml \
      --replace-fail 'networkStatus !== "disconnected" ? Theme.primary' 'networkStatus !== "disconnected" ? Theme.widgetIconColor' \
      --replace-fail 'BluetoothService.connecting) ? Theme.primary' 'BluetoothService.connecting) ? Theme.widgetIconColor'
    # cpu/mem/temp warn colours follow theme (stock = hardcoded neon #ff9933/#ff5555)
    substituteInPlace ../quickshell/Common/Theme.qml \
      --replace-fail 'property color tempWarning: "#ff9933"' 'property color tempWarning: warning' \
      --replace-fail 'property color tempDanger: "#ff5555"' 'property color tempDanger: error'
    # active workspace label: contrast with its pill (stock = surfaceContainer → white-on-white with a light pill)
    substituteInPlace ../quickshell/Modules/DankBar/Widgets/WorkspaceSwitcher.qml \
      --replace-fail 'isActive ? Theme.withAlpha(Theme.surfaceContainer, 0.95)' 'isActive ? Theme.withAlpha(getContrastingIconColor(requestedColor), 0.95)'
    # media pill: neutral, no accent (stock = blue visualizer + solid blue play disc). Order matters: primaryHover ⊃ primary
    substituteInPlace ../quickshell/Modules/DankBar/Widgets/AudioVisualization.qml \
      --replace-fail 'property color barColor: Theme.primary' 'property color barColor: Theme.withAlpha(Theme.widgetTextColor, 0.55)'
    substituteInPlace ../quickshell/Modules/DankBar/Widgets/Media.qml \
      --replace-fail 'color: root._isPlaying ? Theme.primary : Theme.primaryHover' 'color: Theme.withAlpha(Theme.widgetTextColor, 0.12)' \
      --replace-fail 'color: root._isPlaying ? Theme.background : Theme.primary' 'color: Theme.widgetTextColor' \
      --replace-fail 'color: Theme.primary' 'color: Theme.widgetIconColor'
    # multi-monitor pill: lists all ws (workspaceFollowFocus); under the label: bar = open on a screen (bright: this one, dim: another), dot = has windows; no chip/bold (last: diffed against all of the above)
    patch -d .. -p1 < ${./patches/dms-ws-screens.patch}
    # calmer popups + settings: no outlines or accent fills on rows, shorter tiles, thin sliders (SPEC.md § Surfaces)
    patch -d .. -p1 < ${./patches/dms-calm.patch}
    # plain bar (bin/bars style): text + hairlines on a scrim. Pills + dock share one ground, ink and outline. After dms-calm
    patch -d .. -p1 < ${./patches/dms-bar-plain.patch}
    # app icons from yot-icons' map (home/icons.nix), else stock lookup
    patch -d .. -p1 < ${./patches/dms-icons.patch}
    # dms run and dms ipc unpack the UI into one folder and delete each other's half-written copy → no bar at a slow login
    chmod -R u+w vendor/github.com/AvengeMedia/dankgo/shellapp
    patch -d vendor -p1 < ${./patches/dms-extract-lock.patch}
    # what a newcomer sees first; last of the patches
    patch -d .. -p1 < ${./patches/dms-newcomer.patch}
    # Processes: the interface font; the Keyboard Shortcuts page knows none of our keys and offers to set up its own
    sed -i 's/SettingsData\.monoFontFamily/SettingsData.fontFamily/' ../quickshell/Modules/ProcessList/*.qml
    substituteInPlace ../quickshell/Services/KeybindsService.qml \
      --replace-fail 'property bool available: CompositorService.isAqueous || CompositorService.isNiri || CompositorService.isHyprland ||' 'property bool available: CompositorService.isAqueous || CompositorService.isNiri ||'
    # launcher: each built-in entry its own symbol instead of the DMS figure; settings: the name of our theme, not "undefined"
    sed -i 's/"svg+corner:" + dmsLogoPath + "|/"material:/' ../quickshell/Services/AppSearchService.qml
    substituteInPlace ../quickshell/Modules/Settings/ThemeColorsTab.qml \
      --replace-fail '.arg(Theme.getThemeColors(Theme.currentThemeName).name)' '.arg(Theme.getThemeColors(Theme.currentThemeName).name || Theme.customThemeRawData?.name || "Custom")'
    # a notification that came before its popup window was ready was kept but never drawn, and the same one sent again
    # was dropped as a double: at a slow login nobody saw the first message
    substituteInPlace ../quickshell/Modules/Notifications/Popup/NotificationPopupManager.qml \
      --replace-fail '    property Timer sweeper' '    Component.onCompleted: Qt.callLater(() => manager._sync(NotificationService.visibleNotifications))

    property Timer sweeper'
    # Quickshell crashed → dms run ends too, and the loop in hypr/hyprland.lua starts both. Stock waits for everything the
    # shell ever started to close its stderr: no bar until the next login
    substituteInPlace vendor/github.com/AvengeMedia/dankgo/shellapp/supervise.go \
      --replace-fail 'startTime := time.Now()' 'startTime := time.Now(); cmd.WaitDelay = 2 * time.Second'
  '' + o.preBuild;
})
