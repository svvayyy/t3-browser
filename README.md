<p align="center"><img src="docs/images/icon.png" width="96" alt=""></p>
<h1 align="center">T3 Browser</h1>
<p align="center">A small, fast macOS browser that looks like T3 Code and cannot be sunset.</p>

> **This is an unofficial fan project.** It is not affiliated with, endorsed by, or maintained by T3 Tools, Inc.

<p align="center"><a href="https://github.com/svvayyy/t3-browser/releases/latest/download/T3-Browser.dmg"><img src="https://img.shields.io/badge/Download_for_macOS-346bf1?style=for-the-badge&logo=apple&logoColor=white" alt="Download for macOS"></a><br><sub>Signed and notarized. macOS 15 or later, Apple Silicon and Intel.</sub></p>

![T3 Browser with the command palette open](docs/images/palette.png)

## What you get

- **Tabs in a sidebar.** Pin them, drag them, reopen what you closed. In a narrow window the sidebar slides over the page.
- **⌘K for everything.** Open tabs, history, commands and web search in one place.
- **An address bar that remembers.** Type `gi`, get `github.com`.
- **Smooth scrolling with a regular mouse.** WebKit jumps a full notch at a time. This glides.
- **Pages that fit.** Sites with a minimum width shrink to the window instead of running off the edge.
- **Private tabs**, find on page, downloads, per-site zoom, printing, six search engines, light and dark.
- **A sunset.** Press ⌘K and type `sunset`. Don't worry, it is not going anywhere.

It is about 4 MB. It has no account, no telemetry and no AI. Icons come from the sites themselves, never from a lookup service.

## The honest part

It runs on WebKit, the engine that ships with macOS. That is why it is small and easy on the battery. It is also why it renders like Safari, bugs included, and why Chrome extensions do not work.

It is early. Keep your main browser around.

## Build it yourself

You need a Mac on macOS 15 or later, Xcode, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
git clone https://github.com/svvayyy/t3-browser && cd t3-browser
./build.sh app
open "build/Build/Products/Release/T3 Browser.app"
```

## Shortcuts

| Keys | Action | Keys | Action |
|---|---|---|---|
| ⌘K | Search everything | ⌘L | Address bar |
| ⌘T, ⌘W | New tab, close tab | ⇧⌘T | Reopen closed tab |
| ⇧⌘N | New private tab | ⇧⌘C | Copy page address |
| ⌘B | Sidebar | ⌘F | Find on page |
| ⌘[ , ⌘] | Back, forward | ⌘1 to ⌘9 | Jump to a tab |
| ⌃Tab | Next tab | ⌘, | Settings |

## Help out

Good places to start:

- [ ] Spaces and tab folders
- [ ] Split view
- [ ] Import from Arc, Chrome and Safari
- [ ] Web extensions, through Apple's `WKWebExtension`
- [ ] Content blocking
- [ ] Passkeys and password managers
- [ ] Automatic updates

[CONTRIBUTING.md](CONTRIBUTING.md) covers how the code is laid out and how to test a change. Not enough? Fork it!

## Credits

The look comes from reading [T3 Code](https://github.com/pingdotgg/t3code)'s MIT-licensed source; the measurements are in [docs/design](docs/design). The T3B icon is our own and is not a T3 Tools logo. Icons are from [Lucide](https://lucide.dev) (ISC). Their licenses are in `App/Resources`. T3 Browser itself is [MIT](LICENSE).
