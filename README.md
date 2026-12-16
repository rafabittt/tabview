# TabView

Window previews for the macOS Dock.

Point at an app's icon in the Dock and a small panel shows a picture of each of that app's windows. Click a picture and that exact window comes to the front. That is all TabView does.

![TabView showing four windows of an app above the Dock](docs/preview.png)

TabView is free and open source (MIT License). It runs in the menu bar and has no Dock icon of its own.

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

## Permissions and why

TabView asks for two permissions. It asks the first time it starts, and you can also open the request from the menu-bar icon (Set Up Permissions…).

**Accessibility** (required). TabView uses it to notice which Dock icon you are pointing at, to list the app's windows, and to raise, minimize or close the window you pick. It also lets the arrow keys work while the panel is open. Without it TabView does nothing.

**Screen Recording** (optional). TabView uses it only to take small pictures of windows for the panel. The pictures stay in memory and are never saved to disk or sent anywhere. Without it you get a list of window titles instead of pictures. On recent macOS versions the system may ask you again from time to time whether TabView can keep recording the screen. That reminder comes from macOS, not from TabView.

To allow them:

1. Open System Settings › Privacy & Security › Accessibility and turn on TabView.
2. Open System Settings › Privacy & Security › Screen & System Audio Recording and turn on TabView.
3. If macOS asks you to quit and reopen TabView, do it (the welcome window has a Reopen TabView link).

TabView needs no network access and collects nothing.

## What it does not do

- It shows windows on the current Space, plus minimized windows. Windows on other Spaces are not shown.
- It does not replace the app switcher (Command-Tab) and has no widgets.
- It only uses public macOS APIs, with one optional exception: it looks up a window's number through `_AXUIElementGetWindow` when the system provides it, and falls back to matching windows by position and title when it does not.

## Requirements

macOS 14 Sonoma or later.

## Build

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
git clone <this repository>
cd tabview
tools/build.sh                     # Release build, signed with the maintainer's Developer ID
TABVIEW_ADHOC=1 tools/build.sh     # Release build signed ad hoc, for anyone else
```

The app ends up in `build.noindex/Build/Products/Release/TabView.app`. Copy it to `/Applications` before you grant permissions, because macOS ties the permissions to the app's location and signature.

Run the tests:

```sh
xcodegen generate
xcodebuild test -project TabView.xcodeproj -scheme TabView \
  -derivedDataPath build.noindex CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
```

## Credits

Inspired by the idea of Dock window previews in apps like DockDoor and HyperDock; no code from them is used.

## License

MIT. See [LICENSE](LICENSE).
