# Contributing

Small pull requests are the easiest to review. For anything big, open an issue first so nobody builds it twice.

## Layout

| Folder | What is in it |
|---|---|
| `App/Model` | Tabs, history, settings, address parsing, search ranking. No views. |
| `App/Web` | The web view: page loading, downloads, popups, smooth scrolling. |
| `App/UI` | SwiftUI views, colors, the window and the menu bar. |
| `Tests` | Unit tests. |
| `docs/design` | Sizes, colors and motion measured from T3 Code. Check here before picking a number. |

`T3Browser.xcodeproj` is generated from `project.yml` and is not checked in. Run `xcodegen` after adding or removing files.

## Testing a change

```sh
./build.sh test                 # unit tests
./build.sh debug                # debug build
./drive.sh steps.txt            # click through the app and take pictures
```

`drive.sh` starts a debug build with a fresh profile and follows a script, for example:

```
open https://example.com
wait 3
key k cmd
type sunset
shot /tmp/palette.png
quit
```

The commands are listed in `App/UI/DebugDriver.swift`. None of that code is in release builds.

## Ground rules

- Check light mode, dark mode and a 480 pt wide window.
- Private tabs must never write to disk.
- No tracking, and no calls to outside services that the person did not ask for.
- Do not add T3 logos, wordmarks or app icons. T3 Code's license does not cover them.
- Keep it friendly, in code and in comments.
