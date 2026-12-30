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
    # settings window: no pages without effect here: Hyprland layout (hypr/hyprland.lua sets the same values later), window rules (never loaded)
    substituteInPlace ../quickshell/Common/SettingsTabs.qml \
      --replace-fail 'readonly property var structure: [' 'readonly property var elsewhere: ["compositor_layout", "window_rules"]
    readonly property var structure: everything.filter(c => !elsewhere.includes(c.id)).map(c => c.children ? Object.assign({}, c, { "children": c.children.filter(x => !elsewhere.includes(x.id)) }) : c)
    readonly property var everything: ['
    substituteInPlace ../quickshell/Modals/Settings/SettingsModal.qml \
      --replace-fail 'property int currentTabIndex: 0' 'property int currentTabIndex: 10' # opens on Theme & Colors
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
    # app icons from yot-logos' map, else stock lookup
    patch -d .. -p1 < ${./patches/dms-icons.patch}
    # one set of tokens + controls for every surface (design/SPEC.md): monochrome, Lucide icons, sizes from bin/design
    bash ${../desktop/design}/dms/install.sh ..
    patch -d .. -p1 < ${./patches/dms-design.patch}
    # bar icons: one box, one gap, no lines between them; battery drawn to its level. After dms-design
    patch -d .. -p1 < ${./patches/dms-bar-even.patch}
    # dock: "smart hide" = there on an empty workspace, gone once it has a window (stock: only when one touches it)
    substituteInPlace ../quickshell/Services/CompositorService.qml \
      --replace-fail 'if (hyprlandToplevelOverlapsDockEdge(hyprToplevel, screenName, dockPosition, dockThickness, screenWidth, screenHeight))' 'if (hyprToplevel)'
    # hover label: the dock's own glass, as wide as its text
    substituteInPlace ../quickshell/Widgets/DankTooltip.qml \
      --replace-fail 'Theme.withAlpha(Theme.surfaceContainerHigh, Theme.popupTransparency)' 'Theme.withAlpha(Theme.surfaceContainer, SettingsData.dockTransparency)' \
      --replace-fail 'Math.max(120, textContent.implicitWidth + Theme.spacingM * 2)' 'textContent.implicitWidth + Theme.spacingM * 2'
    # letters alone behind the bar, dock on a line; control centre, calendar, search, notifications as short lists; lock screen
    patch -d .. -p1 < ${./patches/dms-panels-and-lock.patch}
    # workspaces as words, all the same width; line under the open one, dot under those with windows
    patch -d .. -p1 < ${./patches/dms-bar-words.patch}
    # one Size for bar, menus and dock (bin/ui-size): slider, OSD; dock: icons alone, more air, one per window
    patch -d .. -p1 < ${./patches/dms-size-dock.patch}
    # the dock's ground: the top bar's strip at the bottom edge, a soft shade in the shape of each icon
    patch -d .. -p1 < ${./patches/dms-dock-shade.patch}
    # "Settings" in Super+D is our own window (desktop/arpeggio/shell/Settings.qml)
    patch -d .. -p1 < ${./patches/dms-settings.patch}
    # lock, sleep, log out, restart, power off: one list for the logo's menu, control centre, Super+D, Super+Shift+Esc
    patch -d .. -p1 < ${./patches/dms-menu.patch}
    # the dock shows a picture of each window over its icon (desktop/design/qml/Peek.qml); bar at the bottom → the dock stands on it
    patch -d .. -p1 < ${./patches/dms-peek.patch}
    # no notification over the lock: its text is hidden there, its glass was not
    substituteInPlace ../quickshell/Modules/Notifications/Popup/NotificationPopup.qml \
      --replace-fail 'visible: !_finalized' 'visible: !_finalized && !IdleService.isShellLocked'
    # marks as strip or boxes too; behind the letters: fade | none | glass | islands (bars set ws, bars set shade)
    patch -d .. -p1 < ${./patches/dms-bar-looks.patch}
    # music in the bar: four bars that move while it plays
    patch -d .. -p1 < ${./patches/dms-bar-music.patch}
    # what stays in the dock is a plain list (~/.config/yotland/dock.txt); open or closed told by strength or a line (bars set open)
    patch -d .. -p1 < ${./patches/dms-dock-kept.patch}
    # what lies behind the dock (nothing, a shelf, a blur), and pills ⇄ plain without a gap: bar and dock turn together
    patch -d .. -p1 < ${./patches/dms-dock-ground.patch}
    # Super+D: Down, Tab or the sign in the box shows every installed app in colour, and hides them again
    patch -d .. -p1 < ${./patches/dms-apps.patch}
    # the battery is a number, and a bolt in front of it while it charges
    patch -d .. -p1 < ${./patches/dms-bolt.patch}
    # Super+D listens until the first key, and a said "open Files for me" does it (bin/listen, design/qml/spoken.js). Without voxtype nothing changes
    patch -d .. -p1 < ${./patches/dms-listen.patch}
    # Super+N turns the dock over on this screen's workspace only
    patch -d .. -p1 < ${./patches/dms-dock-wish.patch}
    # dock: a middle click, or the + beside a window's picture, opens one more; the picture says which workspace
    patch -d .. -p1 < ${./patches/dms-dock-new.patch}
    # a workspace that lived for a blink stayed in the bar
    patch -d .. -p1 < ${./patches/dms-ws-settled.patch}
    # the dock is arranged by hand: icons are picked up, moved, kept or taken off; a thin line before what is only open
    patch -d .. -p1 < ${./patches/dms-dock-hand.patch}
    # a notification: larger, one line under the title, a matte ground that stays when the Glass slider clears
    patch -d .. -p1 < ${./patches/dms-notes.patch}
    # a new still under a moving wallpaper changes at once and says when it is there; the fade between two stills is half as long
    patch -d .. -p1 < ${./patches/dms-wallpaper.patch}
    # every right-click, tray and notification menu is one recipe: Widgets/MenuCard + Ds.MenuRow, sizes Tokens.menu*
    patch -d .. -p1 < ${./patches/dms-menus.patch}
    # one settings window: desktop/design/settings (install.sh put it in). What leads to it: Super+D's rows are its rows, lists without a way back
    patch -d .. -p1 < ${./patches/dms-one-settings.patch}
    # the list behind the bell is the notice card; the shortcut opens that list, on the screen in use
    patch -d .. -p1 < ${./patches/dms-notes-list.patch}
    # control centre: sound and microphone a row each, the icon mutes, the choice of device folds open in place
    patch -d .. -p1 < ${./patches/dms-sound-rows.patch}
    # Super+D: one large field, a card apart under it, few rows; sums, files (bin/find-files), the three switches
    patch -d .. -p1 < ${./patches/dms-command-bar.patch}
    # Super+D asks and does: a plain request, an answer, what was done and its Undo, a draft to send by hand (bin/ask plain | look | do)
    patch -d .. -p1 < ${./patches/dms-ask.patch}
    # the name "Glass" in the control centre: pressed, solid glides to the glass you had, pressed again back
    patch -d .. -p1 < ${./patches/dms-glass-press.patch}
    # Super+D: an eighth larger, no dark veil behind it, the voice level at the left; a plain request stays in the box
    patch -d .. -p1 < ${./patches/dms-ask-calm.patch}
    # "Glass", pressed: light goes across the screen once (Modules/GlassWipe.qml), where the glide was seen to jump
    patch -d .. -p1 < ${./patches/dms-glass-wipe.patch}
    # dms run and dms ipc unpack the UI into one folder and delete each other's half-written copy → no bar at a slow login
    chmod -R u+w vendor/github.com/AvengeMedia/dankgo/shellapp
    patch -d vendor -p1 < ${./patches/dms-extract-lock.patch}
    # lock: letters typed while a wrong password is still being checked were thrown away, so the right one right after it failed too
    patch -d .. -p1 < ${./patches/dms-lock-ahead.patch}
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
