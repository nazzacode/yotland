// Yotland: what the glass needs in Zen. bin/zen-skin writes this block at every login; settings of your own go under it.
user_pref("browser.tabs.allow_transparent_browser", true);
user_pref("widget.transparent_windows", true);
user_pref("zen.widget.linux.transparency", true);
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true); // userChrome.css and userContent.css are read at all
user_pref("zen.view.grey-out-inactive-windows", false); // else a window without the focus turns solid
user_pref("zen.theme.content-element-separation", 0); // page edge to edge, no ring of glass round it
user_pref("ui.key.menuAccessKey", 0); // Alt+letter is a key here, not the hidden menu bar
user_pref("browser.ctrlTab.sortByRecentlyUsed", false); // ctrl+tab in tab order, should the switcher in config.js not run
user_pref("browser.taskbarTabs.enabled", true); // web apps (zen-webapp)
