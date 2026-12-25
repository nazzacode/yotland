# Known limits

- Hyprland is compiled on your machine, because of one small patch and because there is no binary cache yet. Allow 15 minutes to an hour. `yotland.hyprland.resizePatch = false` takes Hyprland from the NixOS cache; you lose resizing tiled windows with the mouse.
- x86_64 only.
- One user per machine.
- NVIDIA is not configured for you. Follow the [NixOS wiki](https://wiki.nixos.org/wiki/NVIDIA).
- In a virtual machine without a GPU there is no blur. That is the `software` profile, not a fault.
- The glass plugins must match the exact Hyprland version. The flake pins all three together; do not override one alone.
- The login screen is plain text.
- The shell's settings are copied once and then belong to you, so a new default bar layout in a later version does not reach you by itself.
- Websites and editors are not glass. For Firefox and Zen there is Glass Mode; for others, nothing yet.
- Web apps need a Chromium-family browser.
- This packaged version has been tested in virtual machines only. The desktop it comes from runs on two machines. Report what happens on yours.
