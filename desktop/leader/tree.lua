-- The leader menu: tap Super (or Super+Space), then type. Shown alphabetically; order here is free.
-- Entry: { key, desc, kids | action, chord = "M-f", alias = "search words", sticky = true, hide = true }
--   key     as typed: "w", "W", "/", "Tab", "space", "Return"
--   action  shell command (a failure shows in the menu) · Lua function · hl.dsp.* dispatcher
--   chord   the direct key for the same thing (M = Super); the menu teaches it, and it works while the menu is open
--   hide    not drawn; the letter works and "/" finds it. For what has a direct key or is rarely wanted
-- Make it yours: copy to ~/.config/yotland/tree.lua and edit. That copy wins.
-- ctx = helpers from hypr/hyprland.lua
return function(ctx, h)
  local dsp = hl.dsp
  local dms = function(t, f) return "dms ipc call " .. t .. " " .. (f or "toggle") end
  local bin = function(cmd) return ctx.base .. "/bin/" .. cmd end
  local page = function(id) return dms("settings", "openWith " .. id) end -- a page of the shell's own settings
  local edit = function(name) return ctx.terminal .. " -e " .. bin("user-lua") .. (name and " " .. name or "") end

  -- keys by rule: first free of name[1], NAME[1], name[2], name[3] … Earlier in the list wins the short key,
  -- so add new apps at the bottom and existing keys never move.
  local autokey = function(apps, fixed)
    local used, out = {}, {}
    for _, n in ipairs(fixed or {}) do used[n[1]] = true; out[#out + 1] = n end
    for _, a in ipairs(apps) do
      local ls = (a[1]:lower():gsub("%A", ""))
      local cands = { ls:sub(1, 1), ls:sub(1, 1):upper() }
      for i = 2, #ls do cands[#cands + 1] = ls:sub(i, i) end
      for _, c in ipairs(cands) do
        if not used[c] then
          used[c] = true
          out[#out + 1] = { c, a[1], a[2], chord = a.chord, alias = a.alias }
          break
        end
      end
    end
    return out
  end

  local apps = {
    { "browser", ctx.browser, alias = "web internet" },
    { "terminal", ctx.terminal, chord = "M-RET", alias = "shell" },
    { "files", ctx.files, chord = "M-e", alias = "folders" },
  }
  for _, w in ipairs(ctx.webapps) do apps[#apps + 1] = { w.name:lower(), "gtk-launch webapp-" .. w.slug, alias = "web app" } end

  return {
    { "space", "launcher", dms("spotlight"), chord = "M-d", alias = "run apps", hide = true },
    { "Return", "terminal", ctx.terminal, chord = "M-RET", alias = "shell", hide = true },
    { ".", "repeat last", h.again, hide = true },

    { "o", "open", autokey(apps, { { "/", "search all apps", dms("spotlight"), chord = "M-d", alias = "find launcher" },
      ctx.add_webapp and { "W", "new web app", "webapp add --notify", alias = "webapps make this page site install add copied address" } or nil }) },

    { "Tab", "workspace", {
      { "Tab", "last workspace", dsp.focus({ workspace = "previous" }), chord = "M-S-x" },
      { "o", "overview", ctx.overview, chord = "M-o" },
      { "e", "exposé", ctx.expose, chord = "tap M twice", alias = "expose find lost window spread grid all windows" },
      { "r", "rename", ctx.name_ws, chord = "M-S-n", alias = "name" },
      { "n", "next", dsp.focus({ workspace = "e+1" }) }, { "p", "previous", dsp.focus({ workspace = "e-1" }) },
      { "m", "move to next monitor", dsp.workspace.move({ monitor = "+1" }), chord = "M-C-, / ." },
    }, hide = true },

    { "c", "capture", {
      { "r", "region", "dms screenshot region", chord = "M-S-s", alias = "screenshot" },
      { "w", "window", "dms screenshot window", chord = "C-Print", alias = "screenshot", hide = true },
      { "s", "screen", "dms screenshot full", chord = "M-C-s", alias = "screenshot" },
      { "c", "colour picker", dms("color-picker"), alias = "color" },
    } },

    { "d", "display", {
      { "w", "pick wallpaper", "wallpick", chord = "M-w" },
      { "]", "next wallpaper", "wallpick next" },
      { "W", "wallpaper off", "wallpick off" },
      { "p", "wallpaper moves / stands still", "wallpick freeze", alias = "pause video animation" },
      { "b", "brightness", {
        { "k", "brighter", dms("brightness", "increment 5 ''"), chord = "M-A-l" },
        { "j", "dimmer", dms("brightness", "decrement 5 ''"), chord = "M-A-h" },
      }, sticky = true },
    }, hide = true },

    { "h", "every key", ctx.cheat_toggle, chord = "M-/", alias = "help shortcuts sheet" },

    { "l", "layout", {
      { "g", "gaps reset", ctx.reset_gaps, chord = "M-S-BackSpace" },
      { "r", "mirror", ctx.on_col("mirror"), chord = "M-m", alias = "flip swap sides" },
      { "t", "transpose", ctx.on_col("transpose"), chord = "M-C-t", alias = "turn columns rows" },
    }, hide = true },

    { "m", "media", {
      { "space", "play / pause", "playerctl play-pause" },
      { "n", "next", "playerctl next" },
      { "p", "previous", "playerctl previous" },
      { "m", "mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
      { "M", "mute mic", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", alias = "microphone" },
      { "o", "next output", dms("audio", "cycleoutput"), alias = "speakers headphones device" },
      { "v", "volume", {
        { "k", "louder", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", chord = "M-A-k" },
        { "j", "quieter", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", chord = "M-A-j" },
      }, sticky = true },
    }, hide = true },

    { "q", "session", {
      { "l", "lock", dms("lock", "lock"), chord = "M-ESC" },
      { "s", "sleep", "systemctl suspend", alias = "suspend" },
      { "E", "log out", dsp.exit(), alias = "logout exit" }, -- capitals: destructive
      { "R", "restart", "systemctl reboot", alias = "reboot" },
      { "P", "power off", "systemctl poweroff", alias = "shut down shutdown" },
      { "m", "power menu", dms("powermenu"), chord = "M-S-ESC", hide = true },
    } },

    { "s", "shell", {
      { "n", "notifications", dms("notifications") },
      { "c", "control centre", dms("control-center"), alias = "quick settings" },
      { "d", "calendar", dms("dash", "toggle ''"), chord = "M-[" },
      { "p", "processes", ctx.terminal .. " -e btop", alias = "btop top" },
      { "v", "clipboard", dms("clipboard"), chord = "M-S-v" },
      { "t", "notepad", dms("notepad"), alias = "notes" },
    }, hide = true },

    { "t", "toggles", {
      { "b", "bluetooth", "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on", hide = true },
      { "w", "wifi", "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on", hide = true },
      { "d", "do not disturb", dms("notifications", "toggleDoNotDisturb"), alias = "dnd" },
      { "l", "night light", dms("night"), alias = "blue light", hide = true },
      { "m", "timer: start, hold", bin("yot-timer"), alias = "pomodoro minutes 25 clock" },
      { "i", "keep awake", dms("inhibit"), alias = "caffeine idle" },
      { "p", "top bar", bin("bars top"), chord = "M-u", alias = "panel hide show" },
      { "n", "dock", bin("bars dock"), chord = "M-n", alias = "bottom bar hide show" },
      { "t", "dark / light", dms("theme"), chord = "M-S-t", alias = "theme mode" },
    } },

    { "x", "scratch", {
      { "x", "scratch layer", ctx.scratch.toggle, chord = "M-'", alias = "show hide" },
      { "s", "window into / out of scratch", ctx.scratch.in_out, chord = "M-S-'" },
      { "d", "drop-down terminal", ctx.scratch.term, chord = "M-S-RET", alias = "quake" },
      { "t", "terminal into scratch", ctx.scratch.scratch_term, alias = "new shell" },
    }, hide = true },

    { "w", "window", {
      { "h", "focus left", dsp.focus({ direction = "left" }), chord = "M-h" },
      { "j", "focus down", dsp.focus({ direction = "down" }), chord = "M-j" },
      { "k", "focus up", dsp.focus({ direction = "up" }), chord = "M-k" },
      { "l", "focus right", dsp.focus({ direction = "right" }), chord = "M-l" },
      { "H", "move left", ctx.tab_move("left"), chord = "M-S-h" },
      { "J", "move down", ctx.tab_move("down"), chord = "M-S-j" },
      { "K", "move up", ctx.tab_move("up"), chord = "M-S-k" },
      { "L", "move right", ctx.tab_move("right"), chord = "M-S-l" },
      { "f", "fullscreen", dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), chord = "M-f" },
      { "m", "maximise", dsp.window.fullscreen({ mode = "maximized", action = "toggle" }) },
      { "v", "float", dsp.window.float({ action = "toggle" }), chord = "M-v" },
      { "p", "pin", dsp.window.pin() },
      { "c", "centre", dsp.window.center(), chord = "M-c" },
      { "q", "close", dsp.window.close(), chord = "M-q" },
      { "R", "restart app", bin("apgo-app restart"), alias = "relaunch" }, -- the whole app, all its windows
      { "Q", "quit app", bin("apgo-app quit"), alias = "close program" },
      { "X", "kill app (force)", bin("apgo-app kill"), alias = "kill program" },
      { ">", "send to next monitor", dsp.window.move({ monitor = "+1", follow = false }), chord = "M-S-, / ." },
      { "u", "urgent / last window", dsp.focus({ urgent_or_last = true }), chord = "M-x" },
      { "t", "tabs on / off", ctx.tab_all, chord = "M-t", alias = "group" },
      { "]", "next tab", dsp.group.next() },
      { "[", "previous tab", dsp.group.prev() },
      { "i", "tab into left", dsp.window.move({ into_or_create_group = "left" }), chord = "M-i" },
      { "o", "pop out of tabs", dsp.window.move({ out_of_group = true }) },
    } },

    -- every setting starts here: the window first, then the same things by key
    { ",", "settings", {
      { "s", "all settings", bin("yot-settings"), chord = "M-p", alias = "preferences control panel system" },
      { ",", "the shell's own settings", dms("settings"), alias = "dms preferences", hide = true },
      { "b", "bar", {
        { "p", "pills", bin("bars style pills"), alias = "panel" }, { "t", "plain text", bin("bars style plain"), alias = "panel" },
        { "e", "at the top", bin("bars edge top"), alias = "edge" }, { "E", "at the bottom", bin("bars edge bottom"), alias = "edge" },
        { "w", "widgets", page("dankbar_widgets"), alias = "what is on the bar" },
        { "s", "to the next screen", bin("bar-screen next"), alias = "monitor move" },
        { "d", "dock", {
          { "w", "an icon per window", bin("bars set dock windows") }, { "a", "an icon per program", bin("bars set dock apps"), alias = "group" } }, alias = "icons" },
        { "k", "workspaces", {
          { "w", "words", bin("bars set ws words") }, { "s", "one strip", bin("bars set ws strip") },
          { "b", "boxes", bin("bars set ws boxes") }, { "d", "drawn small", bin("bars set ws outlines") } }, alias = "marks names" },
        { "h", "behind the letters", {
          { "f", "soft fade", bin("bars set shade fade") }, { "n", "nothing", bin("bars set shade none") },
          { "g", "glass strip", bin("bars set shade glass") }, { "i", "three islands", bin("bars set shade islands") } }, alias = "shade background readable" },
      }, sticky = true },
      { "g", "glass", { -- k up, j down like volume and brightness
        { "j", "clearer", bin("glass-level -0.1"), chord = "M-A-↓", alias = "transparency" },
        { "k", "more tinted", bin("glass-level +0.1"), chord = "M-A-↑", alias = "opaque transparency" },
        { "0", "default", bin("glass-level default"), chord = "M-A-0" },
        { "s", "slider", bin("glass-level show"), chord = "M-A-g" },
      }, sticky = true },
      { "i", "app icons", {
        { "s", "soft (default)", "yot-logos soft" }, { "o", "the apps' own colours", "yot-logos off", alias = "originals logos" },
      } },
      { "f", "font", {
        { "r", "Radio Canada", bin("design font 'Radio Canada'") }, { "s", "Schibsted Grotesk", bin("design font 'Schibsted Grotesk'") },
        { "h", "Hanken Grotesk", bin("design font 'Hanken Grotesk'") }, { "a", "Atkinson Hyperlegible", bin("design font 'Atkinson Hyperlegible Next'") },
        { "i", "Instrument Sans", bin("design font 'Instrument Sans'") }, { "g", "Golos Text", bin("design font 'Golos Text'") }, { "o", "Onest", bin("design font Onest") },
      }, sticky = true },
      { "z", "size + corners", {
        { "=", "everything bigger", bin("ui-size +"), alias = "text zoom scale larger" }, { "-", "everything smaller", bin("ui-size -"), alias = "text zoom scale" },
        { "0", "default", bin("design size default") }, { "l", "slider", bin("ui-size show") },
        { "k", "tabs taller", bin("design tab +") }, { "j", "tabs shorter", bin("design tab -") },
        { "K", "bar taller", bin("design bar +") }, { "J", "bar shorter", bin("design bar -") },
        { "r", "corners rounder", bin("design corner +"), alias = "radius" }, { "s", "corners squarer", bin("design corner -"), alias = "radius" },
        { "c", "corners default", bin("design corner default") },
        { "a", "tabs + bar follow size", bin("design tab auto") .. " && " .. bin("design bar auto") },
      }, sticky = true },
      -- each press reloads Hyprland, which leaves the menu: so not sticky
      { "w", "workspaces", {
        { "k", "one more", bin("yot-workspaces +") }, { "j", "one fewer", bin("yot-workspaces -") }, { "0", "twelve (default)", bin("yot-workspaces default") },
        { "4", "four", bin("yot-workspaces 4") }, { "6", "six", bin("yot-workspaces 6") }, { "8", "eight", bin("yot-workspaces 8") },
      }, alias = "number how many" },
      { "a", "audio", page("audio"), alias = "sound output input", hide = true },
      { "c", "colours", page("theme"), alias = "theme", hide = true },
      { "d", "displays", page("display_config"), alias = "monitor resolution scale screen", hide = true },
      { "l", "lock screen", page("lock_screen"), hide = true },
      { "n", "network", page("network_status"), alias = "wifi ethernet vpn", hide = true },
      { "o", "notifications", page("notifications"), hide = true },
      { "p", "power + sleep", page("power_sleep"), alias = "battery idle suspend", hide = true },
      { "k", "your keys", edit("keys"), alias = "edit keys.lua keybinding binding shortcut" },
      { "u", "your rules and screens", edit(), alias = "edit user.lua window rule monitor" },
      { "m", "this menu", edit("tree"), alias = "edit tree.lua leader arpeggio" },
      { "r", "reload", "hyprctl reload" },
    } },
  }
end
