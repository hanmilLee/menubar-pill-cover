<img src="assets/icon/icon.png" width="128" alt="MenuBarPillCover icon">

# menubar-pill-cover

[한국어](README.ko.md) · [Website](https://hanmillee.github.io/menubar-pill-cover/)

Hide the orange microphone pill and other system indicator pills in the macOS 27 menu bar.

MenuBarPillCover is a tiny menu bar helper that draws a black (or dimmed) capsule over the pills macOS won't let you turn off: the orange microphone pill that shows while any app records, and the blue "System & App Protection Override" pill.

| Before | Black (default) | Dim |
| --- | --- | --- |
| ![Before](images/before.png) | ![After, black](images/after.png) | ![After, dim](images/dim.png) |

## Why

macOS has no setting to hide these pills. Older tricks that dimmed the recording dot stopped working in macOS 26.1, and per-app menu bar hiding tools push the neighbouring icons around instead of leaving a clean gap. This app leaves the system alone and draws a capsule on top of each pill, so the rest of the menu bar stays where it was.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/install.sh | bash
```

The installer downloads the latest release (or builds from source with `swiftc` if the download fails and the Command Line Tools are installed), puts `MenuBarPillCover.app` in `~/Applications`, and adds a LaunchAgent so it starts at login. It starts the app right away and opens the permission pane in System Settings.

Then grant the one permission it needs. The pane is named differently depending on your macOS version:

- macOS 27.3 and later: System Settings > Privacy & Security > System & App Protection Override
- earlier versions: System Settings > Privacy & Security > Accessibility

Turn on MenuBarPillCover there. If it isn't listed, click +, press Cmd+Shift+G, type `~/Applications`, and choose `MenuBarPillCover.app`. The covers appear within a second, and you don't need to restart anything.

On macOS 27.3 the Accessibility pane only lists assistive apps such as screen readers; regular apps that use the Accessibility API are granted under System & App Protection Override.

To upgrade, run the same command again. Your settings are kept, but macOS asks for the permission again after every update. The app is ad-hoc signed, so macOS treats each new build as a new app. The installer removes the old permission entry, so you only need to turn the switch on again.

## Settings

Open MenuBarPillCover again while it runs (double-click it in `~/Applications`, find it with Spotlight, or run `open -a MenuBarPillCover`) and the Settings window appears. The app adds no menu bar icon of its own.

![Settings window](images/settings.png)

- Each pill can be Off, Dim, or Black. Dim lays a translucent capsule over the pill so you can still faintly see it. The microphone pill and the blue System & App Protection Override pill are always listed. Any other Live Activity pill is listed while macOS shows it.
- Dim strength sets how dark the Dim capsule is.
- Start at login adds or removes the LaunchAgent in `~/Library/LaunchAgents`.
- The permission line says whether the app can read the menu bar. Open System Settings goes to the right pane for your macOS version.
- Reset to Defaults sets both pills back to Black and dim strength to 60%.
- Quit stops the app until you open it again or log in again.

Changes apply within a second, and nothing needs a restart.

## Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/uninstall.sh | bash
```

This stops the app and removes the app, the LaunchAgent, its settings, and its permission entry.

## How it works

Every half second the app reads the menu bar items that `com.apple.MenuBarAgent` exposes through the Accessibility API (`AXExtrasMenuBar`), looks for the identifiers it knows, and places a borderless capsule window exactly over each match. The windows ignore the mouse, so clicks go through to the pill underneath. When a pill goes away, its cover goes away too.

It changes no system settings and makes no network requests. It collects nothing. It asks for one permission, Accessibility API access (System & App Protection Override on macOS 27.3), and uses it only to read menu bar item positions.

With more than one display (and "Displays have separate Spaces" on, the macOS default), each display has its own menu bar. macOS reports the pill position for only one of them, so the app puts a cover at the same distance from the right edge on every display, and re-checks when displays change.

## Supported indicators

Tested on macOS 27.3 on one built-in display.

| Indicator | Identifier prefix | Default style | Tested |
| --- | --- | --- | --- |
| Microphone in use (orange pill, "AV Controls") | `av-module-pill` | black | Yes |
| System & App Protection Override (blue pill) | `live-activity-pill-com.apple.accessibility.AXVisualSupportAgent` | black | Yes |
| Camera in use | probably the same `av-module-pill` | black | No, I could not trigger the camera indicator |
| Screen recording (purple dot right of the clock) | none | cannot be covered | Yes: it is a window server status window, not an accessibility item, so the app cannot tell when it is showing |

If your Mac shows another pill, it appears in the Settings window while it is on screen. `--list` (below) prints its identifier.

## Advanced: settings from Terminal

The window stores its settings with `defaults`, so you can change the same keys from Terminal, and the window shows the result. Each target is an identifier prefix mapped to a style: `black` covers the pill with a solid capsule, `dim` lays a translucent black capsule over it.

To see what macOS is showing right now, run this in a terminal (the terminal app needs the same permission for this command):

```sh
~/Applications/MenuBarPillCover.app/Contents/MacOS/MenuBarPillCover --list
```

It prints one line per menu bar item: identifier, description, subrole, and the style that applies (`-` means not covered).

To change the targets, write the whole list. The running app picks it up within a second:

```sh
defaults write io.github.hanmillee.menubar-pill-cover targets -dict \
  av-module-pill black \
  live-activity-pill-com.apple.accessibility.AXVisualSupportAgent dim
defaults write io.github.hanmillee.menubar-pill-cover dimOpacity -float 0.6   # optional, 0 to 1
```

A prefix you add here also gets its own row in the Settings window. `defaults delete io.github.hanmillee.menubar-pill-cover targets` goes back to the built-in list, like Reset to Defaults. The defaults also live at the top of `Sources/main.swift`.

## Limits

- It covers the pill only on screen. The indicator still exists, and macOS still knows the microphone is in use.
- Tested only on macOS 27.3. The pills are private system UI, so an OS update can rename them or move them out of reach and break this app.
- On a second display the cover position is computed, not read from the system, because macOS reports one position. I could not test it with a second display.
- A cover is drawn over the pill even if you have the menu bar set to hide automatically.
- The app is ad-hoc signed, so macOS asks for the permission again after each update. If you replace the app some other way and the covers stop appearing, select MenuBarPillCover in the permission list, remove it with −, and add it again with +. Its switch can look on while macOS ignores it.

## Build from source

```sh
./build.sh
```

This needs the Xcode Command Line Tools and produces `build/MenuBarPillCover.app` (universal, arm64 and x86_64, ad-hoc signed) and `build/MenuBarPillCover.zip`.

## FAQ

### Does it turn off the microphone indicator?
No. The indicator keeps working and macOS still tracks which app uses the microphone. You just don't see the pill.

### Is it a YellowDot alternative?
It solves the same problem. YellowDot's dimming approach stopped working in macOS 26.1; this app uses a different method (covering the pill with a window) that works on macOS 27.3.

### What does it do with my data?
Nothing. It has no network code and keeps no logs beyond a single line in the system log if Accessibility is not granted yet. The only files it writes are its own preferences and, when you turn on Start at login, its LaunchAgent.

### Can it remove the pill instead of covering it?
No. macOS has no setting that removes it. The per-app Live Activity switch under System & App Protection Override leaves the pill in place (I checked on macOS 27.3), and the system agent that draws the pill shows its menu bar item again when something hides it. Tools that do get rid of it push it off the menu bar with spacer items, which can also move or hide the items next to it.

### Which macOS versions does it support?
It runs on macOS 13 and later, but it has only been tested on macOS 27.3, and other versions may name their pills differently. The build is universal; I tested it on Apple Silicon and checked the Intel half under Rosetta, not on an Intel Mac.

### Why does it need this permission?
The pill positions are only available through the Accessibility API, which macOS 27.3 lists under System & App Protection Override (Accessibility on earlier versions). The app reads positions; it never clicks, types, or reads window contents.

## License

MIT
