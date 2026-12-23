# 04. Icons, shared components, settings layout

Source: T3 Code commit 694b469. Paths are relative to `apps/web/src/`; `ui/` means `components/ui/`; `css` means `index.css`.

How the numbers were resolved
- Root font size is 16px (`packages/contracts/src/settings.ts:195`), so `1rem = 16px` and one Tailwind step is 4px.
- The desktop window is wider than 640px, so every `sm:` value applies. Values below are the `sm:` ones. Touch-only classes (`pointer-coarse:`) are left out.
- Heights include the 1px border. "Pad" is the CSS padding; content sits at pad + 1px border.
- The contrast setting is at its default 100, so each `--contrast-x` equals `--x` (css:125-127, 1799-1943).
- Hex comes from oklch, clipped to sRGB. The script was checked against Tailwind's published red-500 `#fb2c36`, blue-500 `#2b7fff`, emerald-500 `#00bc7d`, zinc-500 `#71717b`; all matched.
- Tailwind 4.3.3 (`pnpm-lock.yaml:420`), Base UI 1.9.0 (`pnpm-lock.yaml:3990`), lucide-react 0.564.0 (`pnpm-lock.yaml:12540`).
- Default motion, when a table says "150 std": 150ms `cubic-bezier(0.4, 0, 0.2, 1)` (Tailwind 4.3.3 `theme.css:492-493`).

## 1. Color key used below

Spec 01 owns the full token list. These are the ones components need.

| Name | Light | Dark | Original (light / dark) | css line |
|---|---|---|---|---|
| bg | `#fcfcfc` | `#000000` | oklch(99.2% 0 0) / #000 | 1311, 1392 |
| fg | `#18181b` | `#f5f5f5` | zinc-900 oklch(21% .006 285.885) / neutral-100 oklch(97% 0 0) | 1320, 1394 |
| popover, card | `#ffffff` | `#111111` | white / 97% neutral-950 + 3% white | 1321-1323, 1395-1397 |
| primary, ring | `#1b4ed8` | `#346bf1` | oklch(.488 .217 264) / oklch(.571 .21 264) | 1325, 1349, 1399 |
| on-primary | `#ffffff` | `#ffffff` | white (dark inherits) | 1326 |
| secondary, muted | `#fafafa` | white 3% | zinc-50 oklch(98.5% 0 0) | 1327-1329, 1400-1402 |
| secondary text | `#27272a` | `#f5f5f5` | zinc-800 / neutral-100 | 1328, 1401 |
| muted text, icon-muted, placeholder | `#71717b` | `#a1a1a1` | zinc-500 oklch(55.2% .016 285.938) / neutral-400 oklch(70.8% 0 0) | 1330-1333, 1403 |
| accent (hover fill) | `#f4f4f5` | white 4% | zinc-100 oklch(96.7% .001 286.375) | 1340, 1404 |
| border | `#e4e4e7` | white 8% | zinc-200 oklch(92% .004 286.32) | 1347, 1412 |
| input (control border) | `#d4d4d8` | white 11% | zinc-300 oklch(87.1% .006 286.286) | 1348, 1413 |
| destructive | `#fb2c36` | `#fb414a` | red-500 oklch(63.7% .237 25.331) / 90% red-500 + white | 1342-1346, 1408 |
| destructive text | `#c10007` | `#ff6467` | red-700 / red-400 | 1343, 1350, 1409 |
| warning | `#fe9a00` | `#fe9a00` | amber-500 | 1364 |
| warning text | `#bb4d00` | `#ffb900` | amber-700 / amber-400 | 1365, 1423 |
| info | `#2b7fff` | `#2b7fff` | blue-500 | 1351 |
| info text | `#1447e6` | `#51a2ff` | blue-700 / blue-400 | 1352, 1414 |
| success | `#00bc7d` | `#00bc7d` | emerald-500 | 1362 |
| success text | `#007a55` | `#00d492` | emerald-700 / emerald-400 | 1363, 1422 |
| sidebar (settings nav) | `#fafafa` | `#111111` | zinc-50 / card | 1371, 1426 |
| sidebar row hover | `#fcfcfc` | white 4% (`#1b1b1b` flat) | zinc-25 / accent | 1375, 1428 |
| sidebar row selected | `#ffffff` | white 3% (`#191919` flat) | white / muted | 1377, 1430 |
| sidebar row pressed | `#ffffff` | white 4% | white / accent | 1376, 1429 |
| sidebar icon | `#86858e` | `#8b8b8b` | 85% muted text + 15% sidebar | 138-142 |

The main app sidebar redefines several of these under `[data-app-sidebar]` (css:1440-1484). See spec 02. The settings nav does not sit under that attribute, so it uses the values above.

Flattened dark hovers, for checking pixels: accent on bg `#0a0a0a`, accent on popover `#1b1b1b`, input 32% on bg `#090909`, input 64% on bg `#121212`, border on bg `#141414`, input border on bg `#1c1c1c`.

### Radius
| Token | px | css line |
|---|---|---|
| `rounded` (bare) and `rounded-[.25rem]` | 4 | Tailwind theme.css:508 |
| sm | 4 | 335 |
| md | 6 | 336 |
| lg, `--control-radius` | 8 | 337, 135 |
| xl | 12 | 338 |
| 2xl | 16 | 339 |

### Shared recipes
| Recipe | Value | Source |
|---|---|---|
| Focus ring, standard | Drawn inside the control: 1px bg-color line, then 2px ring-color line. Shows on keyboard focus only. | ui/button.tsx:12 |
| Focus ring, primary button and switched-on switch | Inside: 1px ring color, then 2px white | ui/button.tsx:55, ui/switch.tsx:14 |
| Focus, text fields and select | Border becomes ring color, plus a 3px inner ring at ring 24%. Shadow removed. | ui/input.tsx:66, ui/select.tsx:33 |
| Edge line, light | 1px black 4% along the bottom edge | ui/button.tsx:76 |
| Edge line, dark | 1px white 6% along the top edge; white 2% while pressed | ui/button.tsx:76 |
| Glass popup fill | popover color at 83.6% alpha. Backdrop blur 12px light, 16px dark. No saturation change. | css:152-153, 189, 620-631 |
| Glass popup border | 1px, fg at 10%: `#18181b` 10% / `#f5f5f5` 10% | css:632-637 |
| Popup shadow, light | 0 16px 40px -18px black 55% | ui/menu.tsx:69 |
| Popup shadow, dark | 0 18px 44px -18px black 80% | ui/menu.tsx:69 |
| Disabled | 64% opacity on the whole control, no pointer events | ui/button.tsx:12 |

The glass alpha is 18% solid mixed with 82% of an 80% fill: .18 + .82 x .80 = .836.

## 2. Icons

### Libraries
| Set | Used for | License | Source |
|---|---|---|---|
| lucide-react 0.564.0 | Nearly all UI icons (391 files import it) | ISC, with parts MIT (Feather) | `apps/web/package.json:68`, `pnpm-lock.yaml:12540` |
| `components/Icons.tsx` | Third-party logos (GitHub, VS Code, OpenAI, Apple) and a few filled status glyphs | Logos are other companies' marks | Icons.tsx:5-672 |
| `createLucideIcon` customs | Two one-offs, `snap-shot` and `user-exclamation` | MIT, repo code | SettingsSidebarNav.tsx:77, UserExclamationIcon.tsx:4 |
| `@pierre/icons` 2.0.0-beta.6 | In the lockfile. Not needed for a browser. License not checked: UNSURE | | `pnpm-workspace.yaml:72` |

No "central icons" package turned up in the web app's package.json, the workspace file, or the lockfile.

### Size, stroke, color rules
| Rule | Value | Source |
|---|---|---|
| Default stroke | **1.75**, not lucide's 2, in 24-unit space, round caps and joins | css:1959-1964 |
| Drawn stroke at 16 / 14 / 12px | 1.17 / 1.02 / 0.88px | computed |
| Exception, toast close and expand chevrons | 2.25 | ui/toast.tsx:202, 774 |
| Exception, checkbox tick | 3 | ui/checkbox.tsx:58 |
| Exception, right-click menu icons | 2 (built by hand without the `lucide` class, so the 1.75 rule misses them) | contextMenuFallback.ts:202 |
| Icon in 28 and 32px buttons | 16px | ui/button.tsx:12 |
| Icon in 24px buttons | 14px, but **16px inside an input group** (address bar, find bar) | ui/button.tsx:33, ui/input-group.tsx:48 |
| Icon in 20 and 16px buttons | 12px, set by each caller | settingsLayout.tsx:734 |
| Menu row icon | 16px, muted text color, 80% opacity | ui/menu.tsx:156 |
| Sidebar row icon | 16px, sidebar icon color; full fg on hover and selected | ui/sidebar.tsx:889 |
| Ghost and outline buttons | Icon is muted text color, and stays muted on hover | ui/button.tsx:61, 76 |
| `ghost-muted` buttons | Icon and text go from muted to fg on hover | ui/button.tsx:63 |
| Icon side margin | -2px each side in buttons, menu rows, toggles. Visible icon-to-label gap is the listed gap minus 2. | ui/button.tsx:12 |

### Browser icon table
Files are in `spec/icons/`. All are 24x24, `currentColor`, stroke 1.75 already applied. "T3" means T3 Code uses that icon for that job. OUR PICK means T3 Code has no such control, or uses the icon for something else.

| Need | File | Status | Where T3 Code uses it |
|---|---|---|---|
| Back | arrow-left | T3 | preview/PreviewChromeRow.tsx:121 |
| Forward | arrow-right | T3 | PreviewChromeRow.tsx:140 |
| Reload | refresh-cw | T3 | PreviewChromeRow.tsx:155, ui/refresh-icon.tsx:27 |
| Stop | refresh-cw, **spinning** | T3 | While loading, the reload icon spins (1s linear) and a click stops. PreviewChromeRow.tsx:147-155 |
| Stop, conventional | x | OUR PICK | Only if we want a separate stop glyph |
| Home | house | OUR PICK | T3 uses it for a phone's home button, device/DeviceControlsRail.tsx:74 |
| New tab | plus | T3 | 14px in a 24px `ghost-muted` button, RightPanelTabs.tsx:1856 |
| Close tab | x | T3 | 12px in a 16px button, ui/panel-tab-close-button.tsx:29 |
| Sidebar, open | panel-left-close | T3 | ui/sidebar.tsx:470 |
| Sidebar, closed | panel-left | T3 | ui/sidebar.tsx:470 |
| Search | search | T3 | ui/menu.tsx:110 |
| Page with no favicon | earth | T3 | Imported as `Globe2`, an alias of `earth`. RightPanelTabs.tsx:713 |
| Empty browser page, Browser settings | globe | T3 | preview/PreviewEmptyState.tsx:46, SettingsSidebarNav.tsx:115 |
| Secure (lock) | lock | OUR PICK | The T3 address bar shows no security icon. Icon used at ProviderInstanceCard.tsx:430 |
| Insecure | lock-open | OUR PICK | ProviderInstanceCard.tsx:432 |
| Certificate problem | shield-alert | OUR PICK | |
| Pin / unpin | pin, pin-off | T3 | sidebar/SidebarThreadGroup.tsx:534 |
| Folder | folder | T3 | sidebar/SidebarProjectScopeMenu.tsx:432 |
| Folder, open | folder-open | OUR PICK | T3 uses it for "open folder", ProjectsSettings.tsx:69 |
| New folder | folder-plus | OUR PICK | In the right-click icon set, contextMenuFallback.ts:149 |
| Chevrons | chevron-left, -right, -up, -down, chevrons-up-down | T3 | ui/menu.tsx:389, FindBar.tsx:96-105 |
| More, browser menu | ellipsis-vertical | T3 | preview/PreviewMoreMenu.tsx:76 |
| More, sidebar and lists | ellipsis | T3 | sidebar/SidebarThreadGroup.tsx:486 |
| Settings | settings | T3 | sidebar/SidebarChrome.tsx:301 |
| General settings section | settings-2 | T3 | SettingsSidebarNav.tsx:103 |
| Downloads | download | OUR PICK | T3 uses it for app updates, sidebar/DesktopUpdateStatusIcon.tsx:46 |
| History | history | T3 | "Recently used" heading, PreviewEmptyState.tsx:67 |
| Bookmark | bookmark | OUR PICK | T3 uses it for saved views, SavedViewsMenu.tsx:162 |
| Favorite | star (filled, warning color, when on) | OUR PICK | T3 uses it for favorite models, ProviderModelsSection.tsx:593 |
| Copy | copy, then check when done | T3 | ui/toast.tsx:175 |
| Link | link | T3 | CommandPalette.tsx:1780 |
| Open outside the app | external-link | T3 | PreviewChromeRow.tsx:221 |
| Split view | square-split-horizontal | OUR PICK | T3 uses it to split terminals, ThreadTerminalDrawer.tsx:2165. `columns-2` is its side-by-side diff icon |
| Find in page | text-search | OUR PICK | T3's "Find on page" menu row has no icon, PreviewMoreMenu.tsx:102 |
| Zoom out / in / reset | minus, plus, rotate-ccw | T3 | PreviewMoreMenu.tsx:162-185 |
| Zoom, magnifier style | zoom-in, zoom-out | OUR PICK | |
| Tab playing sound | volume-2 | T3 | 12px in a 16px button, RightPanelTabs.tsx:1172 |
| Tab muted | volume-off | T3 | RightPanelTabs.tsx:1170. `volume-x` is used elsewhere for "speech off" |
| Private window | hat-glasses | OUR PICK | |
| Extensions | puzzle | OUR PICK | |
| Trash | trash-2 | T3 | ProjectSettingsPanel.tsx:651 |
| Check in a menu | t3-menu-check | T3 | Its own path, not lucide's. ui/menu.tsx:248 |
| Check, general | check | T3 | ui/menu.tsx:299 |
| Checkbox tick, mixed | t3-checkbox-check, t3-checkbox-mixed | T3 | ui/checkbox.tsx:48, 63 |
| Warning | triangle-alert | T3 | ui/toast.tsx:122 |
| Error, success, info | circle-alert, circle-check, info | T3 | ui/toast.tsx:118-121 |
| Spinner | loader-circle | T3 | ui/spinner.tsx:32 |
| Picture in picture | picture-in-picture-2 | T3 | PreviewChromeRow.tsx:297 |
| Reset a setting | undo-2 | T3 | settingsLayout.tsx:734 |

Also saved: arrow-up-right, camera, clock, eye-off, keyboard, mouse-pointer-click, palette, panel-right, rotate-cw, shield-check, square-pen, square-terminal. `_contact-sheet.png` shows all of them.

License: files came from the lucide GitHub repo at tag 0.564.0. Ship `spec/icons/LICENSE-lucide.txt` with the app. The three `t3-*` ticks come from T3 Code's MIT source, so keep its MIT notice too.

### Do not copy: T3 marks
`TRADEMARK.md` excludes the T3 names, wordmark, logos, app icons and "visual trade dress" from the MIT license. Nothing below was saved. Leave a slot for our own mark in each place we rebuild.

| Mark | Where |
|---|---|
| Wordmark component | components/T3Wordmark.tsx, apps/mobile/src/components/T3Wordmark.tsx |
| App icon component | components/T3AppIcon.tsx |
| **Sidebar header: wordmark + "Code"** | sidebar/SidebarChrome.tsx:201. 14px, weight 500, 4px gap, mark is one cap-height tall. **Our slot.** |
| **Standalone pages (pairing, welcome)** | ui/standalone-page.tsx:27. Mark 12px tall. **Our slot.** |
| **Launch screen logo, page title** | apps/web/index.html:738, 744. **Our slot.** |
| Favicons, touch icon, manifest | apps/web/public/*, index.html:10-11 |
| Timeline and source control rows | chat/TimelineToolActivityIcon.tsx:227, chat/V2LifecycleRow.tsx:194, SourceControlAppAccessNotice.tsx:55, settings/SourceControlAppSignInSettings.tsx:50 |
| All app icons and `logo.svg` | assets/dev, assets/nightly, assets/prod |

"Visual trade dress" is a broad phrase. It matters if this browser is ever published looking very close to T3 Code. That is a question for Will, not something the source settles.

## 3. Buttons (ui/button.tsx)

Base (line 12): weight 500, radius 8, 1px border, centered content. **Press scales to 0.97**, 150 std, except on buttons that open a menu. Only shadow and scale animate; **fill and text color change instantly**.

### Sizes (lines 19-52)
| Size | Height | Pad x | Gap | Radius | Font / line | Icon |
|---|---|---|---|---|---|---|
| micro | 20 | 5 | 6 | 4 | 11 / 16.5 UNSURE | 12 |
| xs | 24 | 7 | 6 | 8 | 12 / 16 | 14 |
| xs-pill | 20 | 7 | 4 | full | 12 / 16 | 14 |
| sm | 28 | 9 | 6 | 8 | 14 / 20 | 16 |
| sm-pill | 28 | 10 | 6 | full | 14 / 20 | 16 |
| compact | 28 | 7 | 6 | 6 | 14 / 20 (see note) | 16 (see note) |
| **default** | **32** | 11 | 8 | 8 | 14 / 20 | 16 |
| lg | 36 | 13 | 8 | 8 | 14 / 20 | 16 |
| xl | 40 | 15 | 8 | 8 | 16 / 24 | 18 |

Icon-only buttons are square:
| Size | Box | Radius | Icon | Uses in repo |
|---|---|---|---|---|
| icon-tiny | 16 | 8 | 12 | 0 |
| icon-micro | 20 | 4 | 12 | 41 |
| icon-xs-pill | 20 | full | 14 | 0 |
| **icon-xs** | **24** | 8 | 14 (16 in input groups) | **156, the toolbar default** |
| icon-sm | 28 | 8 | 16 | 57 |
| icon | 32 | 8 | 16 | 18 |
| icon-lg | 36 | 8 | 16 | 0 |
| icon-xl | 40 | 8 | 18 | 0 |

"Uses" counts literal `size="…"` props outside tests; dynamic sizes are not counted. The sidebar toggle uses `icon`, forced to 28 (ui/sidebar.tsx:456, css:181).

Note on `compact`: its class asks for 12px text and a 14px icon, but the base `sm:text-sm` and `sm:size-4` rules outrank those above 640px, so 14 and 16 are what should render. Read from the cascade, not from a running build.

### Variants (lines 53-83)
| Variant | Fill | Border | Text | Hover | Pressed / held open | Shadow |
|---|---|---|---|---|---|---|
| default (primary) | primary | primary | white | primary 90% (on bg: `#3160db` / `#2f60d9`) | same fill; top line turns black 8%; no shadow | 0 1px 2px primary 24%; inner top line white 16% |
| destructive | destructive | destructive | white | 90% (on bg: `#fb414a` / `#e23a43`) | as primary | 0 1px 2px destructive 24%; inner top line white 16% |
| outline | popover `#fff` / input 32% = white 3.5% | input | fg, icon muted | accent 50% = `#f4f4f5` 50% / input 64% = white 7% | hover fill, no shadow | 0 1px 2px black 5%, plus edge line |
| destructive-outline | as outline | input | destructive text | border destructive 32%, fill destructive 4% | same, no shadow | as outline |
| secondary | secondary | none | secondary text | 90% of fill | 80% of fill | none |
| **ghost** | none | none | fg, icon muted | accent | accent | none |
| **ghost-muted** | none | none | muted text | accent, text to fg | same | none |
| ghost-destructive | none | none | muted text | accent, text to destructive | same | none |
| ghost-warning | none | none | warning text 64% | warning 24%, text full | same | none |
| warning-outline | warning 8% / 16% | warning 32% | warning text | border 40%, fill warning 16% / 24% | no shadow | 0 1px 2px black 5% |
| glass | bg 80% + blur 12 / 16, saturate 1.14 / 1.08 | border 60% | fg, icon muted | border 100% | same | 0 1px 3px and 0 1px 2px -1px, black 10%; full radius |
| link | none | none | inherits | underline, offset 4 | same | none |
| overlay (on media) | black 70% | none | white 65% | black 90% | same | none |

"Border none" is still a 1px transparent border, so sizes match. Focus uses the standard ring. Disabled is 64% opacity with no shadow or inner line.

Inline text button (lines 115-132): no box, weight 500, gap 2, underline on hover (offset 2). Tones: fg; muted to fg; destructive 80% to 100%.

## 4. Toggle and segmented control (ui/toggle.tsx, ui/toggle-group.tsx)

| | Height | Min width | Pad x | Radius | Font | Icon |
|---|---|---|---|---|---|---|
| default | 32 | 32 | 7 | 8 | 14 / 20, 500 | 16 at 80% |
| sm | 28 | 28 | 5 | 8 | 14 / 20 | 16 |
| xs | 24 | 24 | 3 | 6 | 14 / 20 | 16 |
| lg | 36 | 36 | 9 | 8 | 14 / 20 | 16 |
| segmented item | 24 | 0 | 10 | 6 | 14 / 20 (class asks 12; same note as `compact`) | 16 |

| Variant | Rest | Hover | On | Source |
|---|---|---|---|---|
| default | no fill, fg | accent | input 64%: `#d4d4d8` 64% / white 7% | toggle.tsx:7 |
| ghost | no fill, fg | accent | accent | toggle.tsx:28 |
| outline | bg `#fcfcfc` / white 3.5%, input border, edge line | accent / white 7% | input 64% / input 100% (white 11%) | toggle.tsx:30 |
| segmented | muted text | bg 55% / white 3.5%, text fg | bg `#fcfcfc` / input 72% = white 7.9%; text fg; shadow 0 1px 2px black 10% | toggle.tsx:32 |

Segmented track: fill input 40% (`#d4d4d8` 40% / white 4.4%), radius 8, pad 2, gap 2, total height 28 (toggle-group.tsx:33). Color changes fade over 150 std.

## 5. Text fields

### Input (ui/input.tsx)
| Size | Height | Pad x | Radius | Font | Line |
|---|---|---|---|---|---|
| sm | 28 | 9 | 8 | 14 | 26 |
| compact | 30 | 9 | 6 | 12 | 22-25 |
| **default** | **32** | 11 | 8 | 14 | 22 |
| lg | 36 | 11 | 8 | 14 | 25 |

| State | Look | Source |
|---|---|---|
| Rest | Fill bg `#fcfcfc` / white 3.5%; border input; shadow 0 1px 2px black 5%; edge line | input.tsx:66 |
| Hover | No change | |
| Focus | Border ring; 3px inner ring at 24%; no shadow or edge line; 150 std | input.tsx:66 |
| Invalid | Border destructive 36%; focused 64% with ring destructive 16% / 24% | input.tsx:66 |
| Disabled | 64% opacity, no shadow | input.tsx:66 |
| Placeholder | muted text | input.tsx:22 |

### Input group (ui/input-group.tsx)
A field with icons or buttons inside one border. Radius 8, height 32 with a default input, 36 for `lg` (line 17).

| Part | Value | Line |
|---|---|---|
| Leading icon | 11px from the border edge, 16px, 80% opacity | 48, 78 |
| Text after a leading icon | 8px pad | 8 |
| Trailing buttons | Group pulled 8px toward the edge | 76 |
| Variant default | Same look and focus as Input | 21 |
| **Variant ghost (the address bar)** | No fill or border. Hover: muted 40% (`#fafafa` 40% / white 1.2%). Focus: bg fill, ring border, 3px inner ring 24%. Set to 28 tall. | 25, PreviewChromeRow.tsx:161 |
| **Variant popover (the find bar)** | Glass fill and border, radius 16, 36 tall. Focus: border goes to fg 18%, no ring, no popup shadow. | 23 |

Find bar (FindBar.tsx:61-110): 352px wide, 12px from top and right. The count is 12px with even-width digits, min width 40, destructive color at zero results. Up, down and close are 24px round ghost buttons with 16px icons, 2px apart.

Menu filter field (ui/menu.tsx:94-135): no box. 16px search icon at muted 55%, 14px text, 26px line, bottom border at 70%, which turns ring color on focus.

## 6. Menus

### Dropdown menu (ui/menu.tsx)
| Part | Value | Line |
|---|---|---|
| Popup | Glass, radius 8, popup shadow, min width 160, inner pad 4 | 69-80 |
| Offset from button | 4px. The browser "More" and new-tab menus use 6 | 33, PreviewMoreMenu.tsx:100 |
| **Motion** | **None. Opens and closes instantly** | 68-76 (no transition classes) |
| Row | 28 tall, pad 8 x 4, gap 8, radius 4, 14 / 20 weight 400, fg | 156 |
| Row highlighted | accent fill, instant | 156 |
| Row disabled | 64% opacity | 156 |
| Destructive row | Destructive text and icon; **highlight fill stays accent** | 156 |
| Row icon | 16px, muted, 80%; 6px from row edge, 6px to label | 156 |
| Inset row (no icon) | 32px left pad | 156 |
| Shortcut | Right-aligned, 12 / 16, weight 500, muted text, letter spacing 0.1em | 334-345 |
| Trailing detail | Right-aligned, 14px, muted text, 16px left pad | 349-357 |
| Group label | 12 / 16, weight 500, muted; pad 8 x 6 | 314 |
| Separator | 1px border color, 8px side and 4px top/bottom margin | 327 |
| Checkbox row | 16px check column, 8 gap, 16 right pad, `t3-menu-check` | 205-250 |
| Radio row | No check; chosen row is fg 8% (flat: `#ededed` / `#242424`) | 275 |
| Switch row | Switch 22 x 14 with 12px thumb, 8px travel | 222 |
| Submenu arrow | chevron-right 16px, 80% | 389 |
| Submenu | 0 gap, shifted 5px up so rows line up | 396-405 |

### Right-click menu (contextMenuFallback.ts)
On macOS T3 Code draws its own right-click menu; Windows and Linux desktop use the native one (localApi.ts:69-72). Same glass, radius 8, pad 4, 28px rows, 14px text. Differences:

| Part | Value |
|---|---|
| Width | 128 min, 384 max |
| **Shadow** | **None**. No shadow class or style is set on it |
| Destructive highlight | Destructive 10% fill, destructive text (the dropdown uses accent) |
| Icons | Stroke 2, 16px, muted |
| Trailing detail | 12px, muted |
| Submenu gap | 4px |
| Screen edge margin | 4px |
| Closes on | Esc, outside click, window losing focus |

Keep submenus open while the pointer moves diagonally toward them. T3 does this with a "safe polygon" (`lib/safePolygon`).

## 7. Popover, tooltip

### Popover (ui/popover.tsx)
| Part | Value | Line |
|---|---|---|
| Surface | Glass, radius 8, popup shadow, edge line | 108-118 |
| Widths | auto, 256, 320, 384 | 28-33 |
| Padding | 16; compact 12 x 8; none 0 | 35-39 |
| Offset | 4px below, centered | 47-49 |
| Title | 14px, weight 600, line height 14 | 154 |
| Motion, open and close | Scale 0.98 to 1 and fade, 150 std, from the anchor side | 108 |

### Tooltip (ui/tooltip.tsx, ui/shared-tooltip.tsx)
| Part | Value | Source |
|---|---|---|
| Surface | Solid popover color (not glass), 1px border color, radius 6 | tooltip.tsx:186-189 |
| Shadow | 0 4px 6px -1px and 0 2px 4px -2px, black 5%, plus edge line | tooltip.tsx:189 |
| Text | 12px, line 16.5, weight 400, fg. Pad 8 x 4. One line is 26.5 tall; round to 26 or 27 | tooltip.tsx:186-203 |
| Max width | 320. Code variant 480, mono 11px | tooltip.tsx:191-193 |
| Placement | Above, 4px gap, 5px from window edges | tooltip.tsx:17, 157-158 |
| **Open delay** | **600ms** | shared-tooltip.tsx:35 |
| Next tooltip | No delay if one closed under 400ms ago; moves at once | shared-tooltip.tsx:36 |
| Close grace | 100ms | shared-tooltip.tsx:38 |
| Keyboard focus | Shows at once | shared-tooltip.tsx:514 |
| Motion | Scale 0.98 and fade, 150 std | tooltip.tsx:186 |

## 8. Dialogs (ui/dialog.tsx, ui/dialog-styles.ts, ui/alert-dialog.tsx)

| Part | Light | Dark | Source |
|---|---|---|---|
| Backdrop | bg 60%, blur 4 | bg 64% (black), blur 4 | css:610-618 |
| Surface | bg 80%, blur 12, saturate 1.14 | black 80%, blur 16, saturate 1.08 | css:584-586 |
| Border | `#18181b` 10% | white 8% | css:587-599 |
| Shadow | 0 24px 64px -24px black 65% | 0 24px 72px -20px black 90%; inner top line white 4% | css:592-602 |

| Part | Value | Source |
|---|---|---|
| Size | Max 512 wide, radius 16, 16px from window edges, vertically centered | dialog.tsx:127, 173; dialog-styles.ts:13 |
| Header | Pad 24, gap 8; bottom pad 12 when a body follows | dialog.tsx:241 |
| Title | 20 / 27.5, weight 600 | dialog.tsx:274 |
| Description | 14 / 20, muted | dialog.tsx:284 |
| Body | Pad 24, top 4 after a header; 16 between items; scrolls with a 24px edge fade | dialog.tsx:300 |
| Footer | Top border, muted 72% fill (`#fafafa` 72% / white 2.2%), pad 24 x 16, buttons right, gap 8 | dialog.tsx:260-262 |
| Close button | 32px ghost, x 16px, 8px from top and right | dialog.tsx:140, 187 |
| Motion | Scale 0.98 and fade, 200ms `cubic-bezier(0.4, 0, 0.2, 1)`; backdrop fade 200ms | dialog-styles.ts:2, 11 |
| Nested | Parent shrinks 10%, rises 20px, fades 10% | dialog-styles.ts:11 |
| Confirm dialog | No close button. Cancel is outline, then the action button, 32px each | ConfirmDialogHost.tsx:91-99 |

## 9. Tabs

There is no `ui/tabs.tsx`. T3 Code uses the right panel tab strip for tabs and the segmented control (section 4) for modes. Spec 03 owns tab behavior.

| Tab part | Value | RightPanelTabs.tsx line |
|---|---|---|
| Tab | 24 tall, max 144 wide, radius 6, pad left 6 / right 8, inner gap 2, 4 between tabs | 1273, 1776 |
| Text | 12 / 16, weight 400, truncated | 1273 |
| Rest | No fill, muted text | 1277 |
| Hover | accent 60%, fg text, instant | 1277 |
| Active | accent, fg text. No underline, border or shadow | 1276 |
| Multi-selected | primary 15% (hover 20%), 1px inner primary 50% line | 1279 |
| Leading slot | 16px button. 12px favicon at rest; **hovering the tab swaps it for a 12px x** | ui/panel-tab-close-button.tsx:21-29 |
| Close hover | muted fill, radius 4 | ui/panel-tab-close-button.tsx:21 |
| Audio button | 16px button, 12px icon, after the favicon | 1172 |
| Strip | Topbar height, 8px left pad, 24px edge fade when it overflows, no scrollbar | 1751-1776 |

## 10. Small controls

| Part | Switch default | Switch sm | Source (ui/switch.tsx) |
|---|---|---|---|
| Track | 30 x 18, full radius, pad 2 | 26 x 16 | 14-17 |
| Thumb | 14 | 12 | 29 |
| Travel | 12 | 10 | 29 |
| Off | Track input (`#d4d4d8` / white 11%); thumb bg `#fcfcfc` / muted text `#a1a1a1` | same | 14, 29 |
| On | Track primary; thumb bg: `#fcfcfc` / **black `#000`** | same | 14, 29 |
| Thumb shadow | 0 1px 3px and 0 1px 2px -1px, black 5% | same | 29 |
| Held down | Thumb stretches 10% wider | same | 29 |
| Motion | Track color 200ms std; thumb slide 150ms `ease`; stretch 100ms after a 100ms delay | same | 14, 29 |

| Control | Value | Source |
|---|---|---|
| Checkbox | 16px, radius 4. Off: bg / white 3.5%, input border, edge line. On: primary fill, white tick 12px, stroke 3, no shadow. Focus: 2px ring outline inside. Appears instantly. | ui/checkbox.tsx:6-64 |
| Radio | 16px circle, border fg 55%. On: primary fill, 6px white dot | ui/radio-group.tsx:20-27 |
| Badge default | 18 tall, min 18 wide, pad 3, gap 4, radius 4, 12 / 16 weight 500, icon 12 at 80% | ui/badge.tsx:8-19 |
| Badge sm | 16 tall, 10px text | ui/badge.tsx:22 |
| Badge lg | 22 tall, pad 5, 14px | ui/badge.tsx:20 |
| Badge control | 24 tall, pad 7, radius 8, 12px | ui/badge.tsx:17 |
| Badge colors | primary + white; secondary; outline (bg / white 3.5%, input border); error, info, success, warning: base color 8% / 16% with matching text color | ui/badge.tsx:25-33 |
| Kbd | 20 tall, min 20 wide, pad 4, radius 4, UI font 12 / 16 weight 500, muted text, fill fg 7% (`#ececed` / `#111111` on bg). Groups: 4 gap | ui/kbd.tsx:16-19, 31 |
| Kbd outline | No fill, border fg 15%, 2px bottom, pad 6 | ui/kbd.tsx:18 |
| Separator | 1px, border color | ui/separator.tsx:9 |
| Spinner | loader-circle; 12, 14, 16 or 20px; one turn per 1s, linear | ui/spinner.tsx:8-15, css:726-730 |
| Skeleton | muted text at 15%, radius 4, 8 or full. 2.4s loop: opacity 1 to 0.55 and back in 4 visible steps, not a smooth fade | ui/skeleton.tsx:5-12, css:263, 341-359 |

### Select (ui/select.tsx)
| Part | Value | Line |
|---|---|---|
| Heights | xs 24, **sm 28 (used in settings)**, default 32, lg 36 | 37-43 |
| Pad x / gap | xs 7 / 4, sm 9 / 6, default 11 / 8 | 37-43 |
| Text | 14 / 20 weight 400; xs is 12 / 16 | 24, 43 |
| Radius | 8; xs 6 | 24, 43 |
| Look | Same as Input, with the same focus ring. No hover change | 33 |
| Chevron | chevron-down 14px, icon-muted, 70%, pulled 4px right | 66 |
| Ghost variant | No fill; hover accent, text to fg | 35 |
| Popup | Glass, radius 8, pad 4, at least as wide as the trigger, no motion | 142-163 |
| Position | Default puts the chosen row over the trigger. **Settings turns this off** and opens 4px below, right-aligned | 113-116, IntegrationsSettings.tsx:800-803 |
| Row | Same as a menu row. Chosen: fg 8%, **no checkmark** | 190 |

## 11. Toast (ui/toast.tsx)

| Part | Value | Line |
|---|---|---|
| Position | Top right: 32px from the right, 32px below the topbar | 630, 678-682 |
| Width | 360 max | 678 |
| Surface | Glass, radius 8 | 704 |
| Shadow | 0 20px 25px -5px and 0 8px 10px -6px, black 25% | 704 |
| Padding | 14 left, 12 top/bottom, 14 right (24 with buttons). Stacked-button layout: 14 x 10, gap 8 | 781-784, 390 |
| Title | 14 / 20, weight 500. Icon 16px, 8 gap | 437-456 |
| Description | 14 / 20, muted, 2px below | 273, 431 |
| Icon color | destructive, info, success or warning base color; the spinner is 80% | 453 |
| Buttons | xs (24px), gap 6; main is primary, second is outline | 376-378, 467-493 |
| Close | 24px circle, 6px outside the top right corner. popover 92%, border 60%, x 12px stroke 2.25, muted to fg on hover | 135-140, 774 |
| Motion | Slides in from the right; 500ms `cubic-bezier(0.22, 1, 0.36, 1)`; height 150ms | 704, 729 |
| Stack | Each one behind peeks 12px and is 10% smaller. Hover spreads them, 12px apart | 716-726 |
| Auto close | 5000ms, 3 at most. Base UI 1.9.0 defaults; the app root passes no override | routes/__root.tsx:165 |
| Long errors | 180+ characters: 4 lines, then "Show more" | toast.logic.ts:17, toast.tsx:245-251 |

Small anchored toast ("Copied"): glass, radius 6, 12px text, pad 8 x 4, scale and fade 150 std (858-867).

## 12. Scroll area, card, empty state

| Scrollbar | Value | Source |
|---|---|---|
| Thumb | 6px wide, full radius, no track | ui/scroll-area.tsx:109, 117 |
| Color | `#d9d9d9` / white 36%; hover `#bfbfbf` / white 45% | css:129-130, 187-188 |
| Inset | 1px from the edge, 4px top and bottom | ui/scroll-area.tsx:109 |
| Fade | Hidden at rest. In over 100ms; out over 150ms after a 300ms wait | ui/scroll-area.tsx:109 |
| Content edge fade | 24px, only on sides with more content. Sidebar 12px | ui/scroll-area.tsx:72, ui/sidebar.tsx:834 |

Some panes, including the settings page, use a plain scroller: the same 6px thumb with 3px radius, always visible while content overflows (css:2124-2139).

Card: there is no `ui/card.tsx`. Two patterns stand in for it.
| Pattern | Value | Source |
|---|---|---|
| Group / tile | Radius 12, border at 60% (`#e4e4e7` 60% / white 4.8%), fill card 40% (flat `#fdfdfd` / `#070707`), shadow 0 1px 2px black 5%. Tile pad 12 | settings/SettingsGroup.tsx:21, PageEmptyState.tsx:72 |
| List card | Radius 12, border 70%, bg fill, dividers 60%. Rows pad 12, gap 12, hover accent 40%; title 14 weight 500, subtitle 12 muted | ui/discovery-list.tsx |

Empty state (ui/empty.tsx): centered column.
| Part | Default | Compact | Line |
|---|---|---|---|
| Pad / gap | 48 / 24 | 40 / 16, min height 256 | 6-8 |
| Title | 20 / 28, 600 | 17 / 24, 600 | 7, 92 |
| Description | 14 / 20 muted, 4 below the title | 13 / 18 | 7, 100 |
| Text width | 384 max | same | 33 |

Icon tile: 36px, radius 6, card fill, 1px border, 18px icon, small shadow at 5%. Two blank copies sit behind it at 84% size, tilted 10 degrees left and right (49, 67-83). Page-level version: title 14 weight 600, 28 gap, 600 max width (PageEmptyState.tsx:23-30).

## 13. Settings page

Settings is a **large modal over the app**, not a separate window (AppRouteModal.tsx).

| Frame | Value | Source |
|---|---|---|
| Size | Fills the window minus 40px on each side, max 1280 x 960. The 40px margin applies from 1024px wide; 24px below that | AppRouteModal.tsx:127, 163 |
| Surface | Solid bg, radius 16, 1px border, shadow 0 25px 50px -12px black 40% | 163 |
| Backdrop | Same as dialogs. Click it or press Esc to close | 115, 136 |
| Motion | Scale 0.985 and fade, 150ms `cubic-bezier(0, 0, 0.2, 1)` | 163 |

```
+--------------------------- max 1280 x 960, r16 ---------------------------+
| NAV 240            | HEADER 48, bottom border                             |
| pad 8              | 20 | Settings / General          [Restore] [x 28] | 8 |
| [search 32]        |------------------------------------------------------|
| 8 gap              |        page column max 896, centered                 |
| [row 32]           |        pad 24 top and sides, 48 bottom               |
| 4 gap              |                                                      |
| [row 32]           |        Section title 16/24 semibold (inset 16)       |
| 16 gap             |        10 gap                                        |
| Heading 12         |        +-- group r12 ----------------------------+   |
| 4 gap              |        | 16 | Title 14 medium      [control] | 16|   |
| [row 32]           |        |    | Description 12 muted            |   |   |
|                    |        |---- 1px divider, full width ------------|   |
|                    |        | next row, 12 top and bottom pad         |   |
|                    |        +-----------------------------------------+   |
|                    |        32 gap to the next section                    |
+--------------------+------------------------------------------------------+
```

### Nav (settings/SettingsSidebarNav.tsx)
| Part | Value | Line |
|---|---|---|
| Column | 240 wide including a 1px right border; sidebar fill; pad 8; scrolls with a 12px fade, no scrollbar | 327-333 |
| Search | 32 tall, radius 6, pad 8, gap 8. 16px icon at muted 80%, 14px weight 500 text, "/" key hint. Hover: row hover fill. No focus ring of its own | 335-384 |
| Search shortcuts | Cmd+F or `/` focuses it. Arrows move, Enter opens, Esc clears | 173-284 |
| Search results | Replace the nav list. Rows at least 40 tall: title 14 weight 500, section name 11px | 394-441 |
| Row | 32 tall, radius 8, pad 10, gap 8, 14 / 20 weight 500, 4 between rows | ui/sidebar.tsx:869, 889-904 |
| Row rest | Text muted 80%, icon sidebar icon color | ui/sidebar.tsx:904 |
| Row hover | Hover fill, text and icon fg, instant | ui/sidebar.tsx:889 |
| Row selected | Selected fill, text and icon fg, weight stays 500, no shadow | ui/sidebar.tsx:889 |
| Row focus | 2px inner ring | ui/sidebar.tsx:889 |
| Group heading | 12 / 16, weight 500, muted 80%, 8 inset, 4 above its rows; 16 between groups | 457, 512-518 |

T3's groups, for tone (settingsSearch.ts:146-184): General, Appearance, Chat, Diffs, Keybindings, Voice, SnapShots; **Agents**; **Code**; **Connections**; then Maintenance, Labs, About, Archive. The first and last groups have no visible heading.

### Header (routes/_chat.settings.tsx:174)
48 tall, bottom border, 20 left and 8 right pad. Breadcrumb "Settings / General": 14 weight 500, first part muted, slash icon-muted, last part fg, 12 gap (WorkspaceBreadcrumb.tsx). Close is a 28px ghost button. "Restore device defaults" is an xs ghost button, on General only.

### Page content
| Part | Value | Source |
|---|---|---|
| Column | 896 max (wide 1024, expanded 1152), centered; pad 24 sides, 24 top, 48 bottom | WorkspacePageContainer.tsx:8-21 |
| Between sections | 32 | settingsLayout.tsx:793 |
| Top edge | Content fades out over 24px under the header | settingsLayout.tsx:790, css:167, 644 |
| Section title | 16 / 24, weight 600, in a 28px min row, 16 inset, 10 above the group | settingsLayout.tsx:251-261 |
| Section note | 12 / 16 muted, under the title | settingsLayout.tsx:273 |
| Group | Radius 12, border 60%, fill card 40%, shadow 0 1px 2px black 5% | SettingsGroup.tsx:21 |
| Divider | 1px, border 50% (`#e4e4e7` 50% / white 4%), **full width, not inset** | SettingsGroup.tsx:25 |
| Row | Pad 16 x 12. Label left, control right, vertically centered, 32 between | settingsLayout.tsx:512-517 |
| Row title | 14 / 20, weight 500, fg | settingsLayout.tsx:520 |
| Row description | 12 / 18, muted, 4 below the title, 672 max | settingsLayout.tsx:518, 543 |
| Row hover | None, apart from hidden helper icons appearing | settingsLayout.tsx:512, 535 |
| Row height | One-line title with one-line description: 12 + 20 + 4 + 18 + 12 = 66, plus the divider. Title only with a 28px control: 52 | computed |
| Narrow (group under 512) | Control drops below the text, full width, 12 gap | settingsLayout.tsx:517, 552 |
| Reset button | 20px `ghost-muted`, undo-2 at 12px, beside the title. Shown only when the value was changed | settingsLayout.tsx:703-741 |
| Locked control | 50% opacity, tooltip says why | settingsLayout.tsx:696 |
| "Advanced" fold | 40 tall row, 12 weight 500 muted, chevron-right 14px turns 90 degrees in 150ms; height animates 200ms std | AdvancedSettings.tsx:39-42, ui/collapsible.tsx:29 |

Controls in rows: Switch default (30 x 18), Select sm at 160 wide (IntegrationsSettings.tsx:800), Input sm at 256 wide (same file, `BrowserSearchEngineSetting`), buttons xs or sm. **Changes apply at once; there is no Save button.**

T3's Browser page (IntegrationsSettings.tsx:1693-1734) is a useful model: "Agent access", then "Browsing" (profiles, where links open, search engine, and an Advanced fold with viewport, zoom, appearance), then "Recordings".

Slider (css:1158-1247): track 6px, full radius; filled part primary, rest muted text 22%. Thumb 16px, bg fill, 2px primary border. Hover scales 1.08, drag 0.94, 120ms ease.

## 14. Notes for the native build

- Inner lines and rings are drawn inside the control. In SwiftUI use `strokeBorder`, never `stroke`, or 1px lines blur at 1x.
- Two text heights are fractional: tooltip 16.5 and dialog title 27.5. Round them on Will's 1x screen.
- A 1.17px icon stroke cannot land on whole pixels at 1x. T3 Code has the same softness. Compare 16px and 18px icons on the real screen before changing the stroke.
- AppKit's own menu and tooltip look different from this. Matching T3 Code means custom panels for menus, right-click menus and tooltips, including instant menu opening and the 600ms tooltip delay.
- `NSVisualEffectView` materials will not match "popover color at 83.6% with a 12 or 16px blur" exactly. Over most content the fill is near solid, so test plain color first.

## 15. UNSURE

1. **Compact button and segmented text size.** 14px comes from reading the CSS cascade, not a running build. The class asks for 12px. Compare with the real app.
2. **`micro` button line height.** Its class sets only a font size of 11px, so I infer it inherits the page's 1.5 line height (16.5px). The text is centered in a fixed 20px box.
3. **`compact` and `default` input text line heights.** The box heights are certain. The text is centered, so this should not be visible.
4. **Topbar height on macOS**, which sets the toast's top offset. The CSS default is 52px (css:156); spec 02 should confirm it.
5. **Right-click menu shadow.** None is set in the parts I read, but I did not check a running build.
6. **Trade dress**, as noted in section 2.
