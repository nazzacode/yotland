# hyprglass: liquid-glass shader plugin (blur + edge refraction + specular) for windows and layers.
# v0.8.1 = upstream's pin for Hyprland 0.56.2 (.hyprland-version; 0.8.0 is the hyprpm pin, 0.8.1 adds a
# black-artifact fix). Built via the SAME nixpkgs as programs.hyprland.package (hyprland.nix passes
# unstable.callPackage), so mkHyprlandPlugin links against that exact derivation. Bump both together.
{ lib, hyprlandPlugins, fetchFromGitHub }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprglass";
  version = "0.8.1";

  src = fetchFromGitHub {
    owner = "hyprnux";
    repo = "hyprglass";
    rev = "725383e86a2a79457a81cdbc2ceb33c07363bd8d"; # v0.8.1 = hyprland 0.56.2
    hash = "sha256-yUU0gKu1CXqpUQBtyb3IWNBYZ1bCAm99mfTUV7ceJyg=";
  };

  installPhase = ''
    runHook preInstall
    install -Dm755 hyprglass.so $out/lib/libhyprglass.so
    runHook postInstall
  '';

  meta = {
    description = "Liquid Glass inspired plugin for Hyprland";
    homepage = "https://github.com/hyprnux/hyprglass";
    platforms = lib.platforms.linux;
  };
}
