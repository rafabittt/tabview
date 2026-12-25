# TabView: window previews for the Mac Dock

Free, open-source Mac app that shows a preview of each window when you hover an app in the Dock. [Português](README.pt-BR.md) · [Website](https://rafabitt.com.br/tabview/)

Point at an app's icon in the Dock and a small panel shows a picture of each of that app's windows. Click a picture and that exact window comes to the front. That is all TabView does.

![TabView showing four windows of an app above the Dock](docs/assets/preview-en.png)

TabView is free and open source (MIT License). It runs in the menu bar and has no Dock icon of its own.

## Download

**[Download TabView.dmg](https://github.com/rafabittt/tabview/releases/latest/download/TabView.dmg)** (latest release, macOS 14 Sonoma or later, Apple silicon and Intel).

Open the DMG, drag TabView to Applications and open it. TabView is signed with a Developer ID and notarized, so macOS opens it normally.

If TabView is useful to you, please [star it on GitHub](https://github.com/rafabittt/tabview). It helps more people find it.

## What you can do in the panel

- Click a window to bring it to the front. Minimized windows are restored.
- Hover a window to show its minimize and close buttons.
- Middle-click a window to close it.
- Scroll when an app has more windows than fit.
- Use the arrow keys to move the highlight, Return to open the highlighted window and Esc to close the panel. The app you were typing in keeps the keyboard focus, so typing other keys still goes to it.

Minimized windows are dimmed and marked with a small badge. They are listed after the open windows.

## Settings

Open Settings from the menu-bar icon.

- Open at login
- Pause previews
- Hover delay before the first preview (0 to 1 second)
- Thumbnail size: Small, Medium or Large
- How many windows to show before the panel scrolls
- Arrow keys, Return and Esc on or off
- Never preview: apps that TabView should ignore
- Check for updates automatically (on by default)

## Updates

TabView updates itself with [Sparkle](https://sparkle-project.org). It checks once a day and, when there is a new version, says so at the top of its menu-bar menu. You can also choose Check for Updates… from the menu at any time, or turn the daily check off in Settings. Updates are the same signed and notarized DMGs published on the [Releases](https://github.com/rafabittt/tabview/releases) page, and each one is also signed with the maintainer's update key.

## Permissions and why

TabView asks for two permissions. It asks the first time it starts, and you can also open the request from the menu-bar icon (Set Up Permissions…).

**Accessibility** (required). TabView uses it to notice which Dock icon you are pointing at, to list the app's windows, and to raise, minimize or close the window you pick. It also lets the arrow keys work while the panel is open. Without it TabView does nothing.

**Screen Recording** (optional). TabView uses it only to take small pictures of windows for the panel. The pictures stay in memory and are never saved to disk or sent anywhere. Without it you get a list of window titles instead of pictures. On recent macOS versions the system may ask you again from time to time whether TabView can keep recording the screen. That reminder comes from macOS, not from TabView.

To allow them:

1. Open System Settings › Privacy & Security › Accessibility and turn on TabView.
2. Open System Settings › Privacy & Security › Screen & System Audio Recording and turn on TabView.
3. If macOS asks you to quit and reopen TabView, do it (the welcome window has a Reopen TabView link).

TabView collects nothing. The only network access is the update check (once a day, can be turned off), which downloads the feed at `https://raw.githubusercontent.com/rafabittt/tabview/main/appcast.xml`.

## Without installing anything

macOS can also show all windows of one app: [Control-click the app in the Dock and choose Show All Windows](https://support.apple.com/guide/mac-help/mchlb7beb9af/mac), or press Control-Down Arrow for the app you are using. The windows spread out across the screen. TabView shows them in a small panel next to the Dock icon when you hover it, much like the taskbar previews in Windows.

## What it does not do

- It does not replace the app switcher (Command-Tab) and has no widgets.
- It only uses public macOS APIs, with four optional exceptions, all looked up at run time: `_AXUIElementGetWindow` finds a window's number (without it, windows are matched by position and title), `_AXUIElementCreateWithRemoteToken` finds windows on other desktops (Spaces) and in full screen (without it, only windows on the current desktop and minimized windows are shown), `SLSCopySpacesForWindows` leaves out hidden windows that are on no desktop, and `SLSHWCaptureWindowList` takes pictures of minimized windows and windows on other desktops (without it, they show their picture from the last time they were on screen).
- Windows on other desktops and in full screen are marked "Other Desktop" and show their picture, even if they were opened before TabView. Clicking one takes you to its desktop.

## Requirements

macOS 14 Sonoma or later.

## Build

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
git clone https://github.com/rafabittt/tabview.git
cd tabview
tools/build.sh                     # Release build, signed with the maintainer's Developer ID
TABVIEW_ADHOC=1 tools/build.sh     # Release build signed ad hoc, for anyone else
```

The app ends up in `build.noindex/Build/Products/Release/TabView.app`. Copy it to `/Applications` before you grant permissions, because macOS ties the permissions to the app's location and signature.

Make a signed, notarized release (maintainer only; needs the Developer ID certificate, a notarytool keychain profile and the Sparkle update key in the Keychain):

```sh
tools/release.sh        # tests, archive, export, DMG, notarize, staple, checks, appcast.xml entry
```

Run the tests:

```sh
xcodegen generate
xcodebuild test -project TabView.xcodeproj -scheme TabView \
  -derivedDataPath build.noindex CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
```

The website in `docs/` (GitHub Pages) is generated by `python3 tools/site/build.py` (English and Portuguese).

## Translations

The app is in English and Brazilian Portuguese (`TabView/Localizable.xcstrings`).

## Credits

Made by [Rafael Bittencourt](https://github.com/rafabittt) (TabView · by [rafabittt](https://github.com/rafabittt)).

Updates by [Sparkle](https://sparkle-project.org) (MIT License).

## More free apps

Other free, open-source Mac apps by the same author: [rafabitt.com.br](https://rafabitt.com.br/).

## License

MIT. See [LICENSE](LICENSE).
