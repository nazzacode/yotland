# Web apps

Option: `yotland.webapps`. File: `modules/webapps.nix`.

A site in a window of its own, with a place in the launcher and the leader.

```nix
yotland.webapps.apps = {
  mail = { name = "Mail"; url = "https://mail.example.org/"; keywords = [ "inbox" ]; };
};
```

Setting `apps` replaces the three examples. The leader gives each one a letter under `o`, in order, so the app you add last never moves the others.

They run in Chromium with `--app`. Another Chromium-family browser: `yotland.webapps.browser = "brave";`, and install it yourself. Firefox has no equivalent mode and does not work here.

The tab logo is picked by name from the rules in `hypr/tab-icons.lua`.
