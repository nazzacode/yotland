# webapp + zen-webapp (desktop/webapps): websites as apps, declared in Nix or added by hand. browser = "zen", or a Chromium's command
{ lib, pkgs, yot-logos, browser, apps, idPrefix ? "yotland-webapp-" }:
let
  # the id Zen knows an app by = uuid() in applist.py
  uuid = slug:
    let h = builtins.hashString "sha1" "${idPrefix}${slug}"; s = lib.substring;
    in "${s 0 8 h}-${s 8 4 h}-5${s 13 3 h}-8${s 17 3 h}-${s 20 12 h}";
  manifest = pkgs.writeText "webapps.json" (builtins.toJSON (lib.mapAttrsToList (slug: a: { inherit slug; inherit (a) name url; id = uuid slug; }) apps));
  fill = subst: file: lib.replaceStrings (map (k: "@${k}@") (lib.attrNames subst)) (map (v: "${v}") (lib.attrValues subst)) (builtins.readFile file);
  applist = pkgs.writeTextDir "applist.py" (fill { inherit manifest; prefix = idPrefix; } ../desktop/webapps/applist.py);
  script = name: subst: pkgs.writers.writePython3Bin name { flakeIgnore = [ "E" "W" ]; }
    (fill (subst // { lib = applist; notify = "${pkgs.libnotify}/bin/notify-send"; }) (../desktop/webapps + "/${name}.py"));
in
rec {
  zen-webapp = script "zen-webapp" { pgrep = "${pkgs.procps}/bin/pgrep"; };
  webapp = script "webapp" {
    inherit browser;
    launch = if browser == "zen" then lib.getExe zen-webapp else browser;
    logos = lib.getExe yot-logos;
    paste = "${pkgs.wl-clipboard}/bin/wl-paste";
  };
}
