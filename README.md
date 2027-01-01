<img src="docs/logo.png" alt="Keyboard Lock logo: a white key with a red padlock" width="128">

# Keyboard Lock

A small Mac app that turns off the keys you choose. Use it while you clean your keyboard, when the cat sits on it, or to stop the volume changing by accident.

| Chosen: outlined in blue, still working | Off: solid red |
| --- | --- |
| ![Seven keys outlined in blue under a bar that says "All keys are on"](docs/chosen.png) | ![The same seven keys in red under a bar that says "7 keys are off"](docs/off.png) |

## Install

You need a Mac with Apple silicon, macOS 14 or later, and Xcode. There is no ready-made download yet, so you build it yourself:

```sh
git clone https://github.com/Timmichi/keyboard-lock.git
cd keyboard-lock
./build.sh
open ~/Applications/"Keyboard Lock.app"
```

The first time you turn keys off, macOS asks for permission. Turn on Keyboard Lock in **System Settings > Privacy & Security > Accessibility**, then click the button again.

## Use

1. Open Keyboard Lock, or click its keyboard icon in the menu bar.
2. Click the keys you want off, or drag across an area. **All**, **Sound** and **None** are shortcuts.
3. Click **Turn off**. The menu bar icon becomes a padlock.

Closing the window leaves your keys off. Open the app again to get the window back.

### Turn your keys back on

Any of these works:

- Hold **Left Shift + Right Shift + Esc**. This works even when those keys are off, or something is resting on other keys.
- Click **Turn keys back on**. The mouse and trackpad always work.
- Quit the app.

To use a different combination, click **Change**, hold the keys you want, then let go. It needs at least two keys, and Caps Lock can't be one of them.

## What it can't do

- **Touch ID and the power button** stay on.
- **Password boxes** may still accept typing, because macOS hides those key presses from other apps.
- **The picture** shows a US MacBook keyboard. **All** also covers keys that aren't in the picture, such as a number pad.

## Privacy

Accessibility permission lets an app see what you type, so here is what this one does with it:

- It listens only while keys are off or you are changing the combination.
- It never saves or sends what you type. It has no network code.
- It saves two things on your Mac: the keys you chose and your combination.

The code that listens is in [`Sources/KeyboardLock.swift`](Sources/KeyboardLock.swift).

## Problems

**I can't see the menu bar icon.** On a MacBook with a notch, macOS hides icons that don't fit. Open the app from `~/Applications` to get a window instead.

**It asks for permission again after I rebuild.** Without an Apple Development certificate, macOS treats each build as a new app. Remove Keyboard Lock from the Accessibility list, then allow it again. Signing in to Xcode with an Apple account and creating a certificate there stops this.

## Uninstall

Quit the app, then run:

```sh
rm -r ~/Applications/"Keyboard Lock.app"
tccutil reset Accessibility com.timfs.keyboardlock
defaults delete com.timfs.keyboardlock
```

## Change the code

| File | What it does |
| --- | --- |
| `Sources/KeyFilter.swift` | Decides which key presses to block and when to unlock |
| `Sources/KeyboardLock.swift` | Receives key presses from macOS and drops the blocked ones |
| `Sources/Keys.swift` | The keyboard layout and key codes |
| `Sources/PanelView.swift` | The window |
| `Sources/KeyboardLockApp.swift` | Starts the app and shows the menu bar icon |
| `check/main.swift` | Tests for the blocking rules |
| `icon/draw.swift` | Draws the logo |

`./build.sh` runs the tests, builds the app and installs it in `~/Applications`.

## License

[MIT](LICENSE)
