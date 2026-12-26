# <img src="resources/AppIcon.svg" width="56" height="56" align="middle" alt=""> Blood Paste

Copy a draft, place the cursor in a text field and press a Stream Deck key. Blood Paste types the clipboard text into the frontmost macOS app and exits. There's no background listener, network connection or clipboard history.

[Website and demo](https://lukasfb.github.io/blood-paste/) · [Download for Mac](https://github.com/LukasFB/blood-paste/releases/download/v1.0.0/Blood-Paste-1.0.0-arm64.zip) · [Releases and checksums](https://github.com/LukasFB/blood-paste/releases)

![Blood Paste. You copy. It types.](docs/assets/social.jpg)

## Set up

You'll need an Apple silicon Mac running macOS 15 or later. The download is signed by feine bande GmbH and notarized by Apple.

1. Unzip the download and move **Blood Paste.app** into Applications.
2. In **System Settings → Privacy & Security → Accessibility**, add the app with **+** and enable it. If macOS asks for clipboard access, allow it. After granting access, focus your text field again and relaunch the app.
3. In Stream Deck, assign **System → Open** to a key. Drag the installed app into the action's app field.
4. Copy a short sample and try the key in an empty document. Keep the intended field focused until typing stops.

## What happens on launch

- **1–1,000 characters** — Sends a key-down and key-up pair per Unicode grapheme, with an 18 ms pause between pairs. A combined emoji counts as one character.
- **More than 1,000** — Shows a warning before sending any keys. Empty or non-text clipboards also produce a warning.
- **Line breaks** — Sends Shift+Return for LF, CR or CRLF. No extra Return is added. Check how your target app handles Shift+Return before using multiline drafts.
- **Focus changes** — Stops when another app becomes active. Switching fields or windows in the same app can redirect typing.

The app never invokes Paste. It uses the current keyboard layout and supplies Unicode text for each event. Editors can handle synthetic input differently. This utility makes no promises about detection or ranking on any service.

## Build and test

Install Xcode Command Line Tools and [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22). The build uses Blood from `~/.blood/bin` or your PATH.

```sh
make test
make app
```

[Blood](src/main.blood) validates the draft, sequences key presses and checks the target before each one. The [macOS bridge](native/mac.m) reads the pasteboard and creates Quartz keyboard events. The tests use a private pasteboard and an offscreen text view. They don't type into other apps.

The local build in `dist/Blood Paste.app` is ad hoc signed. After replacing a build you may need to remove and re-add the app in Accessibility settings.

## License

Blood Paste is licensed under the [MIT License](LICENSE). The [fonts bundled with the website](docs/assets/fonts/) retain their SIL Open Font Licenses.
