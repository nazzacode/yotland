<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/img/logo-dark.svg"><img src="docs/img/logo-light.svg" height="72" alt="Yotland"></picture></p>

<h3 align="center">A beautiful computer.</h3>

<p align="center">Every app, every website, one quiet design.</p>

<p align="center">
<a href="https://nazzacode.github.io/yotland/"><img src="docs/img/badge/website.svg" height="28" alt="Website"></a>
<a href="docs/install.md"><img src="docs/img/badge/install.svg" height="28" alt="Install"></a>
<a href="docs/use.md"><img src="docs/img/badge/docs.svg" height="28" alt="Docs"></a>
<a href="docs/install.md"><img src="docs/img/badge/nixos.svg" height="28" alt="NixOS 26.11"></a>
<a href="LICENSE"><img src="docs/img/badge/licence.svg" height="28" alt="Licence: MIT"></a>
<a href="#alpha-version"><img src="docs/img/badge/alpha.svg" height="28" alt="Alpha version"></a>
</p>

<a href="https://nazzacode.github.io/yotland/"><img src="docs/img/hero.webp" alt="The overview: six named workspaces over a lake at dusk. A window is dragged from one to another, and opened there."></a>

<p align="center"><a href="docs/use.md">First ten minutes</a> · <a href="docs/change.md">Change it</a> · <a href="docs/generated/keys.md">Keys</a> · <a href="docs/generated/options.md">Options</a> · <a href="docs/fix.md">When it breaks</a> · <a href="docs/roadmap.md">Roadmap</a></p>

A desktop environment for Linux: deterministic tiling, tab-based, keyboard-driven, AI native, one design language throughout. Built on NixOS and [Hyprland](https://hyprland.org).

## Why I built it

Steve Jobs called the computer a bicycle for the mind. You sit on it all day, so it should be a beautiful one.

Some apps have glass. Then you open a website, and it is a solid box. Yotland makes the websites glass too, in the Zen browser. As far as I know, it is the first desktop that does.

I have been interested in operating systems and interfaces for close to a decade. I always wanted to build my own, and it was far too much work. AI made it possible. It isn't perfect yet.

> Linux is only free if your time has no value.
>
> Jamie Zawinski

With AI, now my time is free.

## Glass everywhere, websites included

<img src="docs/img/glass.webp" alt="The control centre over a painting of ships. It turns from dark to light glass and back.">

Bar, menus, tabs, terminal and websites share one glass.

- One slider for the whole desktop, from solid light through clear to solid dark. It is in the control centre; `Super+Alt+↑` more, `Super+Alt+↓` less.
- The tint is calculated from the wallpaper, so text stays readable.
- Monochrome. The colour comes from the wallpaper. Only the logos in the dock and the launcher keep quiet colours.
- Websites need the Zen browser and [one option](docs/change.md#zen), which is off by default. Without it they stay solid.

## One design language

One font, one set of colours, sizes and shapes. The sizes are in one file, the colours in the theme of the shell, and every part of the desktop reads them. Ask the AI for something new and it is built from the same parts, so it fits.

## Glass Mode

<a href="https://github.com/nazzacode/glass-mode"><img src="docs/img/glass-mode.webp" alt="A white Wikipedia page turns into dark glass"></a>

Turns websites into glass. A [browser extension](https://github.com/nazzacode/glass-mode); `yotland.zen.enable = true;` fetches it and gives Zen the glass of the desktop. Zen itself comes as a Flatpak. Not possible in Chrome, untested in Firefox.

- Styles for 35 sites so far: Gmail, Google Calendar, Spotify, WhatsApp, GitHub, DuckDuckGo and more.
- Any other site: automatic glass, in beta.

## Web apps

Opens any website as its own app window, with its own icon and tab, in the launcher and the menu. `webapp add example.org`, no rebuild. They run in Chromium; with the Zen option on, in Zen, with your logins and as glass. [More](docs/change.md#web-apps)

## One-colour logos

The logos of apps and websites are redrawn as one set. In the tabs, the bar and the notifications they have one colour, and its shade follows the wallpaper. In the dock and the launcher they keep quiet colours.

## Ask your computer

The whole system is text files, with instructions for AI agents. [AGENTS.md](AGENTS.md) tells your AI where things are and how to check a change.

## Off until you turn it on

- **[Zen](docs/change.md#zen)**: glass, keys and web apps for the Zen browser, which comes from Flathub. `yotland.zen.enable`
- **[Tasks](docs/change.md#tasks-answers-dictation)**: your next ones from Linear, on an empty workspace. Needs a Linear key. `yotland.todo.enable`
- **[Answers](docs/change.md#tasks-answers-dictation)**: a question in `Super+D` gets one. Needs an Anthropic key, and you pay for it there. `yotland.ask.model`
- **[Dictation](docs/change.md#tasks-answers-dictation)**: `Super+S`, speak, `Super+S`, and it types what you said. Runs on your computer, with a speech model you fetch once. `yotland.dictation.enable`

Your editor and your other programs are yours to add. Yotland brings the desktop and [a short list](modules/programs.nix) to start with: Firefox, a terminal, files, text, pictures, PDFs, video, a calculator.

## Parts of the desktop

Tabstack, Arpeggio, Wallpick and Glass Mode have their own pages and also work without Yotland. The first three are newer here than on their pages.

<table>
<tr>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/arpeggio"><img src="docs/img/arpeggio.webp" alt="The menu of letters after a tap on Super"></a><br><b><a href="https://github.com/nazzacode/arpeggio">Arpeggio</a></b><br>The letter menu. Tap <code>Super</code>, then a letter or two. It shows the direct key as you go.</td>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/wallpick"><img src="docs/img/wallpick.webp" alt="Wallpapers on a tilted shelf. Two are chosen, and the terminal and the editor take their colours from them."></a><br><b><a href="https://github.com/nazzacode/wallpick">Wallpick</a></b><br>The wallpaper manager. Pictures, films, moving patterns. Six patterns are included. <code>Super+W</code></td>
</tr>
<tr>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/tabstack"><img src="docs/img/layout.webp" alt="Three tabs. The front one becomes a tile beside the others, and then a tab again."></a><br><b><a href="https://github.com/nazzacode/tabstack">Tabstack</a></b><br>The windows. A new one opens as a tab, full size. Move it sideways and it is a column. Columns always fit the screen.</td>
<td width="50%" valign="top"><a href="docs/use.md#keys"><img src="docs/img/keys.webp" alt="The key sheet: every key by group"></a><br><b>Keyboard shortcuts</b><br><code>Super</code> goes, <code>Super+Shift</code> moves. The same for windows, workspaces and monitors. <code>Super+/</code> shows them all.</td>
</tr>
</table>

The pictures come from a test machine, with programs opened beforehand and six named workspaces; the default is twelve, numbered.

## One setup, several computers

- One repository for all of them. Change it once, then pull and rebuild on each.
- A bad update? Pick the version before it when the computer starts.
- If the config breaks, the last version that loaded keeps running, and a notification names the error. [When it breaks](docs/fix.md)

## Alpha version

Expect bugs. I use Yotland every day on a desktop and a laptop, but the public version has only been tested in virtual machines. [Report problems on GitHub](https://github.com/nazzacode/yotland/issues).

## Install

**Try it in a virtual machine.** On any x86_64 Linux with Nix and flakes:

```sh
nix run github:nazzacode/yotland#vm
```

The virtual machine draws on the CPU: no blur, no animation, a still wallpaper. The first run downloads about 3 GB and compiles four small programs.

**Start it from a USB stick.** It shows the glass and changes nothing on your disk. [Make the stick](docs/install.md#3-from-a-usb-stick)

**Install it from the stick,** without knowing NixOS: click "Install". It takes one whole disk and asks before it does.

**Add it to NixOS 26.11,** with flakes:

```nix
# flake.nix
inputs.yotland.url = "github:nazzacode/yotland";

# configuration.nix, with yotland.nixosModules.default in your modules
yotland = {
  enable = true;
  user = "you";
  host = { keyboard = "us"; profile = "light"; };  # "full" on a discrete GPU
};
```

Rebuild, log out, choose Yotland, tap `Super`. [Full instructions](docs/install.md)

Every part has its own switch: `yotland.bar.enable = false;` keeps your own bar. [Only some of it](docs/change.md#only-some-of-it)

Not on NixOS: Tabstack, Arpeggio and Wallpick each work alone, on other distributions too.

## Later: a headset

Glass must stay readable over anything, windows must be reachable from the keyboard alone, and the interface must stay small: the same three things a headset needs, where there is no monitor edge, a mouse is awkward, and every window floats over the world. Yotland is where I work those out on a flat screen first.

## Taking part

What comes next is on the [roadmap](docs/roadmap.md). To work on it: [CONTRIBUTING](.github/CONTRIBUTING.md). Everything the desktop runs is in [`desktop/`](desktop), the NixOS options are in [`modules/`](modules).

## Credits

The window model owes most to i3's tabbed layout, PaperWM and niri. The leader comes from Emacs which-key and Spacemacs.

[Hyprland](https://github.com/hyprwm/Hyprland), [Dux](https://github.com/duxlabs-dev/dux-shell) (DankMaterialShell until 2.0), [Quickshell](https://quickshell.org), [hyprglass](https://github.com/hyprnux/hyprglass), [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall), [Ghostty](https://ghostty.org), [keyd](https://github.com/rvaiya/keyd), [Simple Icons](https://simpleicons.org).

In the pictures: Sanford Gifford, [A Home in the Wilderness](https://clevelandart.org/art/1970.162), 1866, and Fitz Henry Lane, [Harbor of Boston, with the City in the Distance](https://clevelandart.org/art/2004.35), c. 1846–47, both CC0, Cleveland Museum of Art. Lake in the Sierra Nevada, Albert Bierstadt, 1867, and a page of Oliver Byrne’s Euclid, 1847, both public domain. A Wikipedia page, CC BY-SA 4.0, with a photograph by [PtrQs](https://commons.wikimedia.org/wiki/File:Chartres_RosetteNord_121_DSC08241.jpg) (CC BY-SA 4.0). Arisaig by [SR Photies](https://commons.wikimedia.org/wiki/File:Arisaig_Sunset_West_coast_of_Scotland_-_Flickr_-_SR_Photies.jpg) (CC BY-SA 2.0), cropped. [All credits](https://nazzacode.github.io/yotland/credits.html). All other wallpapers were drawn for Yotland. The paintings and photographs are not included.

MIT, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise. Not affiliated with or endorsed by the NixOS Foundation or any project above. NixOS is a trademark of the NixOS Foundation.

<p align="center">Made by <a href="https://x.com/nazzasharp">Nazza</a></p>
