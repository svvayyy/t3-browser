# T3 Browser

> **This is an unofficial fan project.** It is not affiliated with, endorsed by, or maintained by T3 Tools, Inc.

A small macOS browser (SwiftUI and AppKit around WKWebView) styled after T3 Code. The design values come from reading T3 Code's MIT-licensed source at commit 694b469; the specs are in `spec/`. It uses no T3 logo, wordmark or app icon. T3 Code's MIT license is in `App/Resources/LICENSE-t3code.txt`.

**Sunset this browser:** press ⌘K and type "sunset". Don't worry, it is not going anywhere.

Icons: lucide 0.564.0 (license in `App/Resources/icons`).

Build (needs Xcode and xcodegen): `./build.sh test`, `./build.sh app`. `./drive.sh <commands>` runs a debug build through scripted steps and takes pictures of its own window.
