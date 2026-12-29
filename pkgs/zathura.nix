# zathura with glass pages (its mupdf plugin, as nixpkgs ships it): a clear "paper" colour takes the page's paper out
{ zathuraPkgs }:
(zathuraPkgs.overrideScope (_: prev: {
  zathura_core = prev.zathura_core.overrideAttrs (old: { patches = (old.patches or [ ]) ++ [ ./patches/zathura-glass-pages.patch ]; });
})).zathuraWrapper
