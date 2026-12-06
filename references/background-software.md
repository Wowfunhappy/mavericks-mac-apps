# Background software: a preference pane and an agent

Contents
1. When this applies
2. The two parts
3. Rules for the pane
4. Rules for the agent
5. Project layout and building
6. How the parts talk to each other
7. Installing, testing, troubleshooting

## 1. When this applies

An app has a window the user works in. Some software has none: it remaps keys, syncs a folder, watches for something, downloads on a schedule. The user's whole interaction with it is choosing its settings. That is not an app. Build it as:

- a **background agent** that does the work, with no Dock icon, no menu bar and no window, and
- a **preference pane** in System Preferences, which is its entire user interface.

| The request | Build |
|---|---|
| "Remap my mouse buttons", "run a script when I press the media keys" | Pane and agent |
| "Keep this folder backed up", "download new episodes automatically" | Pane and agent |
| "Show me my downloads and let me manage them" | App (the user works in a window); it may keep running with its window closed |
| "A music player", "a mail client" | App, however long it stays open |
| "A menu bar clock/weather/status item" | Pane and agent; the pane has a "Show in menu bar" checkbox if a menu bar item is truly needed (see `menus.md` section 12) |

Do not give background software a Dock icon, a main window that exists only to hold an On/Off switch, a setup assistant, or a menu bar item as its only interface.

## 2. The two parts

```
MyApp.prefPane/                       installed in ~/Library/PreferencePanes
  Contents/
    Info.plist                        NSPrincipalClass = MyAppPane, the icon and its label
    MacOS/
      MyApp                           the pane: a loadable bundle, loaded by System Preferences
      MyApp Agent.app/                the agent: a background-only app (LSBackgroundOnly)
        Contents/Info.plist
        Contents/MacOS/MyAppAgent
    Resources/
      MyApp.png, MyApp@2x.png         the 32-point icon shown in System Preferences
```

Templates, in `assets/templates/prefpane/`: `MyAppPane.h/.m`, `MyAppAgent.m`, `MyAppShared.h`, `Info-prefpane.plist`, `Info-agent.plist`, `build.sh`. They form a complete working example: one setting that reaches the running agent the moment it changes, and an agent that runs only while that setting gives it something to do.

## 3. Rules for the pane

- **It lives in System Preferences**, in the Other row, under a 32-point icon and a label of one or two short words (`NSPrefPaneIconFile`, `NSPrefPaneIconLabel`). The label is the product's name, not "Settings" or "Preferences".
- **668 points wide, always.** The height is whatever the content needs; System Preferences resizes its window to fit. Don't make the pane taller than about 600 points; use a tab view for more.
- **Changes take effect at once.** No OK, Apply, Save or Cancel. The window's close button and Show All are how the user leaves.
- **The pane shows settings and nothing about the agent.** No "Enable MyApp" checkbox, no Start or Stop button, no "running" or "starts at login" status text. The user chooses what they want done; that there is a process doing it is not their concern. Every setting is phrased as what happens ("Back button: Mission Control"), and each has a choice that means nothing happens (None, Never, an empty list) where that makes sense.
- **The agent runs exactly when the settings give it something to do.** After every change the pane works out whether any setting calls for the agent, and installs or removes it to match (`-settingsNeedAgent` and `-updateAgent` in the template). A freshly installed pane starts with nothing running until the user chooses something.
- **With every setting at its "nothing" choice, the Mac is as if the pane had never been installed**, apart from the pane itself. Nothing is running, nothing starts at login, and nothing the product made is left on disk: no launchd job, no settings file, no folder in Application Support or Caches, no log file. The pane removes each of these when the last setting that needed it goes back to "nothing". The template does this for the job and for the settings (a "nothing" choice is stored as no value, and the empty settings file is removed); do the same for anything else the pane or the agent creates. This covers what the product itself put there, not the system's own records of it (its icon cache, its list of panes), and not folders that other software shares, such as `~/Library/LaunchAgents`. Never delete the user's own files: things the product downloaded or produced for them stay.
- **Layout** as in an app's preferences window (`windows.md` section 12): regular-size controls, labels right-aligned in one column ending in colons, controls left-aligned in the next, 20-point margins, groups separated by space or a separator line. Use `MVKControls`.
- **No windows of its own.** Use a sheet on the System Preferences window for a question (`[[[self mainView] window] beginSheet:…]`), the standard Open panel for choosing files.
- **Help button** at the bottom right if there is help.
- If the product can be removed, the pane does not need an Uninstall button: removing the pane from System Preferences (Control-click > Remove) is the system's way. Setting everything back to its "nothing" choice must leave nothing running.

## 4. Rules for the agent

- **Invisible.** `LSBackgroundOnly` in its `Info.plist`. It never opens a window, never shows a menu bar, never appears in the Dock or the app switcher.
- **Started and stopped by launchd**, through a job file in `~/Library/LaunchAgents` that the pane writes when the settings first call for the agent and deletes when they stop calling for it. While the job exists the agent also starts at login. Never add a login item, and never have the agent relaunch itself.
- **Tells the user things with Notification Center** (`NSUserNotification`), sparingly, for events they would want to know about. If something needs a decision, the notification says so and the pane is where it gets resolved. No alerts or windows from the agent.
- **Reads its settings when told to.** It applies a changed setting immediately; the user must never have to restart anything.
- **Quiet and light.** No polling loops; use timers, file-system events, or event taps. Log problems with `NSLog`, not to a window.
- **Exits cleanly** when launchd stops it (SIGTERM), and by itself if it finds its settings leave it nothing to do.

## 5. Project layout and building

```
MyApp/
  DESIGN.md
  build.sh                     (assets/templates/prefpane/build.sh)
  Info.plist                   (Info-prefpane.plist)
  Agent-Info.plist             (Info-agent.plist)
  src/                         the pane
    MyAppPane.h  MyAppPane.m  MyAppShared.h  MVKControls.h  MVKControls.m
  agent/                       the agent
    MyAppAgent.m
  tools/                       the icon scene (icons-and-images.md section 3); build.sh scales the pane's 32-point icon from it
  Resources/                   optional: strings, images, help
  build/MyApp.prefPane         (output)
```

Copy the templates into place and rename throughout, files included:

```sh
sed -i '' 's/MyApp/Beacon/g' Info.plist Agent-Info.plist build.sh src/*.h src/*.m agent/*.m
for f in src/MyApp* agent/MyApp*; do mv "$f" "$(echo "$f" | sed 's/MyApp/Beacon/')"; done
```

Then replace `com.example` with the real identifier prefix in the same files.

- `./build.sh` compiles the pane with `-bundle` and `-framework PreferencePanes`, compiles the agent as an ordinary executable, and assembles the bundle.
- `./build.sh install` quits System Preferences, copies the pane to `~/Library/PreferencePanes`, restarts the agent if it was running, and opens the pane.
- `./build.sh uninstall` stops the agent and removes the pane, the launchd job and the settings.

Facts that differ from building an app:

- **Class names are global inside System Preferences.** Every pane is loaded into the same process. Start every Objective-C class name in the pane with the product's name (`BeaconPane`, `BeaconRuleCell`). Don't add `MVKMainMenu`, `MVKDrawerController` or `MVKPreferencesWindowController` to a pane; `MVKControls` is safe because it defines functions, not classes.
- **No nib**: override `-loadMainView`, build the view, call `setMainView:` and return it. Set `setInitialKeyView:` to the first control.
- **`-willSelect`** runs each time the pane is opened; refresh the controls from the stored settings there, and call `-updateAgent` so the launchd job matches them. **`-didUnselect`** runs when the user leaves.
- **Never use `NSUserDefaults` in the pane.** There it is System Preferences' own domain. Use the functions in `MyAppShared.h`, which read and write the product's own domain with `CFPreferences`.
- **A pane cannot be reloaded.** After rebuilding, System Preferences must quit before the new code is used; `./build.sh install` does that.
- **The agent keeps running the previous build** until its job is reloaded; `./build.sh install` does that too.
- There is no menu bar to build and no `./build.sh check`.

## 6. How the parts talk to each other

| Need | Mechanism (all in the templates) |
|---|---|
| Settings both parts can read | One `CFPreferences` domain: `MyAppSetting(key)`, `MyAppSetSetting(key, value)` |
| Pane tells the agent a setting changed | `MyAppSetSetting` posts a Darwin notification (`CFNotificationCenterGetDarwinNotifyCenter`); the agent observes it and calls `-readSettings` |
| The settings call for the agent | `-updateAgent` writes `~/Library/LaunchAgents/<label>.plist` (with the agent's real path, `RunAtLoad`, and `KeepAlive` on crash only) and runs `launchctl load`, which starts it now and at each login |
| The settings stop calling for it | `-updateAgent` runs `launchctl unload`, then deletes the job file |
| Agent tells the pane something the user must see there (a key just pressed while assigning it, a problem only the user can fix) | A second Darwin notification in the other direction, observed between `-willSelect` and `-didUnselect`. Darwin notifications carry no data: put the data in the settings domain first. |

## 7. Installing, testing, troubleshooting

Verification routine: zero warnings; `./build.sh install`; a screenshot of the pane (nothing clipped, 668 wide, no on/off switch or status text); with every setting at its "nothing" choice confirm no job and no process exist; choose a setting that needs the agent and confirm both appear; change a setting and confirm the agent reacted; set everything back and confirm both are gone and that no file of the product's remains (`ls ~/Library/Preferences ~/Library/LaunchAgents ~/Library/Application\ Support ~/Library/Caches | grep -i myapp` prints nothing after about ten seconds); `./build.sh uninstall` when finished testing on someone else's machine.

| Do this | With |
|---|---|
| See the pane's window size and take its picture | `osascript -e 'tell application "System Events" to tell process "System Preferences" to get {position, size} of window 1'`, then `screencapture -x -R<x,y,w,h> shot.png` |
| Operate a control without the mouse | `osascript -e 'tell application "System Events" to tell process "System Preferences" to click checkbox "Show in menu bar" of window 1'` |
| Is the agent running? | `launchctl list \| grep com.example.MyApp`; `pgrep -lf MyAppAgent` |
| Read the agent's log | `grep MyAppAgent /var/log/system.log \| tail` |
| Read the stored settings | `defaults read com.example.MyApp` |
| See why the pane failed to load | `grep "System Preferences" /var/log/system.log \| tail` |

| Symptom | Likely cause |
|---|---|
| "Could not load MyApp preference pane" | `NSPrincipalClass` doesn't match the class name; the executable name doesn't match `CFBundleExecutable`; or the bundle wasn't compiled with `-bundle` |
| The pane opens but shows the previous version | System Preferences was not quit before installing |
| Console message "Class X is implemented in both …" and odd behavior | A class name in the pane collides with another pane's; rename it with the product prefix |
| A setting saves but reappears wrong, or lands in `com.apple.systempreferences` | `NSUserDefaults` was used in the pane |
| The agent doesn't react to a change | It observes a different notification name, or reads a different domain, than `MyAppShared.h` defines |
| The agent starts and immediately exits, over and over | It crashes at launch (see the system log); `KeepAlive` restarts it after a crash |
| The agent shows a Dock icon | `LSBackgroundOnly` missing from `Agent-Info.plist` |
