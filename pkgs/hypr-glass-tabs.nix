# hypr-glass-tabs: frosted-glass groupbar (one rounded surface per group, hover ×, close animation).
# Upstream tests only Hyprland 0.56.2 (efb5099) and checks the full ABI on load; build with the same
# nixpkgs as programs.hyprland.package. $out = the runtime dir its installer would create:
# glass-tabs.so + load.lua/style.lua/drag.lua, so `dofile(<out>/load.lua)` works unchanged.
{ lib, hyprlandPlugins, fetchFromGitHub, hyprland, lua, librsvg }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hypr-glass-tabs";
  version = "1.2.1-unstable-2026-09";

  src = fetchFromGitHub {
    owner = "EwhenJoo";
    repo = "hypr-glass-tabs";
    rev = "93a842dc4932d40c1b7e4454dc24907645bb7592";
    hash = "sha256-RY/POUuBWp3MsDrsY7d5yKmTXz3tQ4QdHyV01rZfGKw=";
  };

  # Yotland: per-tab tiles w/ gaps (≈ VS Code glass), monochrome app logos (SVG via librsvg, rules live in hypr/tab-icons.lua), app-name suffix stripped, centred Inter (long: left + fade, no ellipsis)
  # glass-tabs-case: optional look, one plate around tabs + window (hl.plugin.glass_tabs.case, CASE in glass.lua)
  patches = [ ./patches/glass-tabs-yotland.patch ./patches/glass-tabs-case.patch ];
  # 1-tab group = no bar (= native disable_when_only, set in glass.lua); title size = design token (design/tokens.json); hl.plugin.glass_tabs.font(name, px) changes it live (glass.lua, bin/design)
  postPatch = let t = lib.importJSON ../desktop/design/tokens.json; text = toString t.text; in ''
    substituteInPlace src/main.cpp \
      --replace-fail 'pango_font_description_from_string("Inter, JetBrainsMono Nerd Font Propo 13")' 'pango_font_description_from_string(fontName.c_str())' \
      --replace-fail "absolute_size(font,13*PANGO_SCALE)" "absolute_size(font,fontPx*PANGO_SCALE)" \
      --replace-fail 'std::format("{}:{}:{}:{}:{}:{}:{}:{}",box.w' 'std::format("{}:{}:{}:{}:{}:{}:{}:{}:{}:{}",fontName,fontPx,box.w' \
      --replace-fail 'class GlassPass' 'std::string fontName="${t.font}, JetBrainsMono Nerd Font Propo"; int fontPx=${text};
class GlassPass' \
      --replace-fail 'int luaIcons(lua_State* L) {' 'int luaFont(lua_State* L) {
    fontName=std::string(luaL_checkstring(L,1))+", JetBrainsMono Nerd Font Propo"; fontPx=std::clamp(int(luaL_checknumber(L,2)),8,40);
    return luaTheme((lua_pushboolean(L,light),lua_replace(L,1),L));
}
int luaIcons(lua_State* L) {' \
      --replace-fail '"icons",luaIcons);' '"icons",luaIcons); HyprlandAPI::addLuaFunction(handle,"glass_tabs","font",luaFont);' \
      --replace-fail "m_group->current()!=w) return;" "m_group->current()!=w || w->m_group->size()<2) return;" \
      --replace-fail "!owner->m_group || owner->hasPopupAt(point)) return {};" "!owner->m_group || owner->m_group->size()<2 || owner->hasPopupAt(point)) return {};"
  '';

  buildInputs = [ lua librsvg ];
  makeFlags = [ "HYPRLAND_INCLUDE=${hyprland.dev or hyprland}/include/hyprland" ];
  buildFlags = [ "build/glass-tabs.so" ];

  installPhase = ''
    runHook preInstall
    install -Dm755 build/glass-tabs.so $out/glass-tabs.so
    install -Dm644 -t $out config/load.lua config/style.lua config/drag.lua
    install -Dm755 -t $out config/update-theme.sh
    mkdir -p $out/lib && ln -s ../glass-tabs.so $out/lib/libglass-tabs.so
    runHook postInstall
  '';

  meta = {
    description = "Frosted glass group bar for Hyprland";
    homepage = "https://github.com/EwhenJoo/hypr-glass-tabs";
    platforms = lib.platforms.linux;
  };
}
