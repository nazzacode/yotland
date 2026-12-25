-- The leader menu: tap Super (or Super+Space), then type. Shown alphabetically; order here is free.
-- Entry: { key, desc, kids | action, chord = "M-f", alias = "search words", sticky = true }
--   key     as typed: "w", "W", "/", "Tab", "space", "Return"
--   action  shell command (a failure shows in the menu) · Lua function · hl.dsp.* dispatcher
--   chord   the direct key for the same thing (M = Super); the menu teaches it
-- Make it yours: copy to ~/.config/yotland/tree.lua and edit. That copy wins.
-- ctx = helpers from hypr/hyprland.lua
return function(ctx, h)
  local dsp = hl.dsp
  local dms = function(t, f) return "dms ipc call " .. t .. " " .. (f or "toggle") end
  local bin = function(cmd) return ctx.base .. "/bin/" .. cmd end
  local layout = function(l) return function() hl.config({ general = { layout = l } }) end end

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
    { "space", "launcher", dms("spotlight"), chord = "M-d", alias = "run apps" },
    { "Return", "terminal", ctx.terminal, chord = "M-RET", alias = "shell" },
    { ".", "repeat last", h.again },

    { "o", "open", autokey(apps, { { "/", "search all apps", dms("spotlight"), chord = "M-d", alias = "find launcher" } }) },

    { "Tab", "workspace", {
      { "Tab", "last workspace", dsp.focus({ workspace = "previous" }) },
      { "o", "overview", dms("hypr", "toggleOverview"), chord = "M-o" },
      { "r", "rename", dms("workspace-rename", "open"), chord = "M-S-n", alias = "name" },
      { "m", "move to next monitor", dsp.workspace.move({ monitor = "+1" }), chord = "M-C-, / ." },
    } },

    { "c", "capture", {
      { "r", "region", "dms screenshot region", chord = "M-S-s", alias = "screenshot" },
      { "w", "window", "dms screenshot window", chord = "C-Print", alias = "screenshot" },
      { "s", "screen", "dms screenshot full", chord = "S-Print", alias = "screenshot" },
      { "c", "colour picker", dms("color-picker"), alias = "color" },
    } },

    { "d", "display", {
      { "w", "pick wallpaper", "wallpick", chord = "M-w" },
      { "]", "next wallpaper", "livewall next" },
      { "W", "wallpaper off", "livewall off" },
      { "p", "pause wallpaper", "livewall pause" },
      { "P", "resume wallpaper", "livewall resume" },
      { "b", "brightness", {
        { "k", "brighter", dms("brightness", "increment 5 ''") },
        { "j", "dimmer", dms("brightness", "decrement 5 ''") },
      }, sticky = true },
      { "g", "glass", {
        { "h", "clearer", bin("glass-level -0.1"), chord = "M-A--", alias = "transparency" },
        { "l", "more tinted", bin("glass-level +0.1"), chord = "M-A-=", alias = "opaque transparency" },
        { "0", "default", bin("glass-level default"), chord = "M-A-0" },
        { "1", "clear", bin("glass-level 0") }, { "2", "light tint", bin("glass-level 0.25") },
        { "3", "tinted", bin("glass-level 0.75") }, { "4", "solid", bin("glass-level 1") },
      }, sticky = true },
    } },

    { "h", "help", {
      { "k", "key sheet", ctx.cheat_toggle, chord = "M-/" },
      { "d", "key list (searchable)", dms("keybinds", "toggle yotland") },
    } },

    { "l", "layout", {
      { "d", "dwindle", layout("dwindle") },
      { "m", "master", layout("master") },
      { "c", "centred", layout("lua:centred") },
      { "s", "scrolling", layout("scrolling") },
      { "\\", "cycle", ctx.cycle_layout, chord = "M-\\" },
      { "g", "gaps reset", ctx.reset_gaps, chord = "M-BackSpace" },
    } },

    { "m", "media", {
      { "space", "play / pause", "playerctl play-pause" },
      { "n", "next", "playerctl next" },
      { "p", "previous", "playerctl previous" },
      { "m", "mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" },
      { "M", "mute mic", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", alias = "microphone" },
      { "o", "next output", dms("audio", "cycleoutput"), alias = "speakers headphones device" },
      { "v", "volume", {
        { "k", "louder", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+" },
        { "j", "quieter", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" },
      }, sticky = true },
    } },

    { "q", "session", {
      { "l", "lock", dms("lock", "lock"), chord = "M-ESC" },
      { "s", "suspend", "systemctl suspend", alias = "sleep" },
      { "m", "power menu", dms("powermenu"), chord = "M-S-ESC" },
      { "R", "reboot", "systemctl reboot", alias = "restart" }, -- capitals: destructive
      { "P", "power off", "systemctl poweroff", alias = "shutdown" },
      { "E", "log out", dsp.exit(), alias = "exit" },
    } },

    { "s", "shell", {
      { "n", "notifications", dms("notifications") },
      { "c", "control centre", dms("control-center"), alias = "quick settings" },
      { "d", "dashboard", dms("dash") },
      { "p", "processes", ctx.terminal .. " -e btop", alias = "btop top" },
      { "v", "clipboard", dms("clipboard"), chord = "M-S-v" },
      { "t", "notepad", dms("notepad"), alias = "notes" },
    } },

    { "t", "toggles", {
      { "b", "bluetooth", "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on" },
      { "w", "wifi", "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on" },
      { "d", "do not disturb", dms("notifications", "toggleDoNotDisturb"), alias = "dnd" },
      { "l", "night light", dms("night"), alias = "blue light" },
      { "i", "keep awake", dms("inhibit"), alias = "caffeine idle" },
      { "p", "top bar", bin("bars top"), chord = "M-p", alias = "panel hide show" },
      { "n", "dock", bin("bars dock"), chord = "M-n", alias = "bottom bar hide show" },
      { "t", "dark / light", dms("theme"), chord = "M-S-t", alias = "theme mode" },
    } },

    { "x", "scratch", {
      { "x", "scratch layer", ctx.scratch.toggle, chord = "M-'", alias = "show hide" },
      { "s", "window into / out of scratch", ctx.scratch.in_out, chord = "M-S-'" },
      { "d", "drop-down terminal", ctx.scratch.term, chord = "M-S-RET", alias = "quake" },
      { "t", "terminal into scratch", ctx.scratch.scratch_term, alias = "new shell" },
      { "c", "slot: centre", ctx.scratch.to("c") },
      { "h", "slot: left", ctx.scratch.to("l") },
      { "l", "slot: right", ctx.scratch.to("r") },
      { "k", "slot: top", ctx.scratch.to("t") },
      { "j", "slot: bottom", ctx.scratch.to("b") },
    } },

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
      { "m", "maximise", dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), chord = "M-m" },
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
      { "]", "next tab", dsp.group.next(), chord = "M-]" },
      { "[", "previous tab", dsp.group.prev(), chord = "M-[" },
      { "i", "tab into left", dsp.window.move({ into_or_create_group = "left" }), chord = "M-i" },
      { "o", "pop out of tabs", dsp.window.move({ out_of_group = true }), chord = "M-S-o" },
    } },

    { ",", "config", {
      { "r", "reload", "hyprctl reload" },
      { "s", "shell settings", dms("settings") },
      { "u", "your Lua file", ctx.terminal .. " -e sh -c 'mkdir -p ~/.config/yotland; ${EDITOR:-nano} ~/.config/yotland/user.lua'", alias = "edit user.lua" },
    } },
  }
end
