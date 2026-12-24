# 03. Browser chrome and command palette

Source: t3code @ 694b469. Everything was read from source; nothing was run. Sizes are CSS px at 100% interface size (1rem = 16px), window wider than 768px (so Tailwind `sm:`/`md:` rules are resolved in), macOS desktop app, default theme, default contrast (100).

**Path shorthand** (all under `apps/web/src/` unless noted)
`CSS`=index.css · `CR`=components/preview/PreviewChromeRow.tsx · `PV`=components/preview/PreviewView.tsx · `MM`=components/preview/PreviewMoreMenu.tsx · `ES`=components/preview/PreviewEmptyState.tsx · `UN`=components/preview/PreviewUnreachable.tsx · `FB`=components/FindBar.tsx · `PFB`=components/preview/PreviewFindBar.tsx · `RU`=components/preview/PreviewRecentUrlCard.tsx · `ZI`=components/preview/ZoomIndicator.tsx · `FI`=components/preview/PreviewFaviconIcon.tsx · `RT`=components/RightPanelTabs.tsx · `SH`=components/preview/PreviewPanelShell.tsx · `DT`=browser/BrowserDeviceToolbar.tsx · `HS`=browserHistoryStore.ts · `BTN/IG/IN/KBD/MENU/CMD/DLG/AC/TT/STT/SA`=components/ui/{button,input-group,input,kbd,menu,command,dialog-styles,autocomplete,tooltip,shared-tooltip,scroll-area} · `CP`=components/CommandPalette.tsx · `CPL`=CommandPalette.logic.ts · `CPR`=CommandPaletteResults.tsx · `CPC`=CommandPaletteContent.tsx · `PS`=packages/shared/src/paletteSearch.ts · `PRV`=packages/shared/src/preview.ts · `KB`=packages/shared/src/keybindings.ts · `MGR`=apps/desktop/src/preview/Manager.ts · `DW`=apps/desktop/src/window/DesktopWindow.ts

**Tailwind defaults.** node_modules is not installed in the clone, so stock Tailwind v4 values come from knowledge, not the repo: default transition 150ms, `ease-in-out` and default curve = cubic-bezier(.4,0,.2,1), `ease-out` = cubic-bezier(0,0,.2,1), `rounded` = 4px, text-xs 12/16, text-sm 14/20, text-xl 20/28, text-2xl 24/32, and the zinc/neutral/red palette. The conversion script reproduced red-500 #fb2c36, blue-500 #2b7fff, zinc-500 #71717b.

---
## 1. Tokens used here

| Token | Light | Dark | Source |
|---|---|---|---|
| background | #fcfcfc `oklch(99.2% 0 0)` | #000000 | CSS:262,1311,1392 |
| foreground | #18181b zinc-900 | #f5f5f5 neutral-100 | CSS:1320,1394 |
| popover, card | #ffffff | #111111 (neutral-950 97% + white) | CSS:1321-1323,1395-1397 |
| primary, ring | #1b4ed8 `oklch(.488 .217 264)` | #346bf1 `oklch(.571 .21 264)` | CSS:1325,1349,1399 |
| primary-foreground | #ffffff | #ffffff | CSS:1326 |
| muted, secondary | #fafafa zinc-50 | #ffffff @3% | CSS:1327,1329,1400,1402 |
| muted-foreground, placeholder, icon-muted | #71717b zinc-500 | #a1a1a1 neutral-400 | CSS:1330-1333,1403 |
| accent | #f4f4f5 zinc-100 | #ffffff @4% | CSS:1340,1404 |
| border | #e4e4e7 zinc-200 | #ffffff @8% | CSS:1347,1412 |
| input (control border) | #d4d4d8 zinc-300 | #ffffff @11% | CSS:1348,1413 |
| destructive | #fb2c36 red-500 | #fb414a (red-500 90% + white) | CSS:1342,1346,1408 |
| warning / success | #fe9a00 / #00bc7d | same | CSS:1362,1364 |

- `--contrast-*` colors are pass-through at the default contrast (base 100%, boosts 0%): CSS:125-127,1797-1944. Default 100: packages/contracts/src/settings.ts:177.
- Radii: sm 4, md 6, lg 8, xl 12, 2xl 16; `--control-radius` 8. CSS:135,335-340,1310.
- Fonts: UI = -apple-system (SF Pro). Mono = ui-monospace / SF Mono. CSS:210-215.
- Lucide icons draw at stroke-width 1.75 in a 24 grid, not 2. CSS:1961-1964. A 14px icon has a ~1.02px stroke, 16px ~1.17px.

### Shared control: 24px icon button (`icon-xs`)
Every toolbar button here. BTN:11-12,32-33,60-61

| Property | Value |
|---|---|
| Size / radius / border | 24×24, radius 8, 1px transparent border |
| Glyph | 14px. **16px inside a text field group** (find bar, open-external) |
| Rest (ghost) | no fill, icon muted-foreground |
| Hover | fill accent; icon color unchanged |
| Pressed | scale 0.97, 150ms (skipped for buttons that open a menu) |
| Active mode (`secondary`) | fill secondary (#fafafa / white 3%); hover secondary @90% BTN:78-79 |
| Keyboard focus | 2px inset ring in ring color (plus 1px background offset) |
| Disabled | opacity 0.64, no pointer events |

### Tooltip
Radius 6, 1px border, popover fill, text 12px, line height 1.375, padding 8×4, max width 320, 4px above the control. Opens after 600ms; reopens instantly within 400ms of another closing; 100ms close grace. Fades and scales from .98 over 150ms. TT:157-203, STT:35-38,566. No tooltip on the URL field: it has a trigger but no popup (CR:162-200).

---
## 2. Vertical stack

| Band | Height | Notes |
|---|---|---|
| Tab strip | 52 | `--workspace-topbar-height`; also the titlebar and drag region. CSS:156, RT:1749-1757 |
| Toolbar (docked "inline" panel) | **28 + 12px bottom margin = 40** | no visible border. CR:100, CSS:1134-1139 |
| Toolbar (sheet mode) | 40 | 1px bottom border, border color @60%. CR:100 |
| Device toolbar (optional) | 38 | browser/browserViewportLayout.ts:20 |
| Page | rest | background fill, clips. PV:1141 |

- The desktop panel is always `mode="inline"` (chat/ChatRightPanel.tsx:55), so the borderless 28+12 version is what people see. Both add up to 40.
- Docked panel: 1px left border, default width 540, min 360, max = min(70% of window, row width − 360). hooks/usePreviewPanelInlineSize.ts:14-18,81-87; SH:196. Resize handle 8px wide, its line 1px, transparent, border on hover, primary @60% on drag or focus. preview/RightPanelResizeHandle.tsx:22-29.
- Panel open/close animation defaults to **0ms (off)**. packages/contracts/src/settings.ts:187.

---
## 3. Tab strip

### Layout
- Strip: left padding 8, right 12 when it holds layout controls (112 without), 4px gaps. RT:1751-1752
- Tabs scroll horizontally, no scrollbar, 24px edge fade on whichever side has more. RT:1760-1764, SA:72
- `+` button follows the last tab: 24px, `ghost-muted` (icon muted, foreground on hover), Plus 14px, tooltip below "Add panel surface (⌘T)". RT:1832-1857
- On overflow, two 24px ghost chevrons appear at the right, 2px apart, each disabled at its end. Step = max(120, 75% of the viewport), smooth. RT:1360-1368,1925-1972
- A vertical mouse wheel scrolls the strip sideways. The active tab is scrolled into view. RT:1669-1695

### One tab
RT:1258-1287, components/ui/panel-tab-close-button.tsx:18-31

| Property | Value |
|---|---|
| Height / max width / radius | 24 / 144 / 6. No min width: hugs its title, never shrinks |
| Padding / gap | left 6, right 8, gap 2 |
| Text | 12/16, regular, one line, ellipsis |
| Icon slot | 16×16, radius 4, holding a 12×12 icon |
| Rest | no fill, muted-foreground |
| Hover | accent @60% (light over canvas #f7f7f8, dark white 2.4%), text foreground |
| Active | accent fill, text foreground. No border, underline or shadow |
| Multi-selected | primary @15% fill, 1px inset ring primary @50%; hover @20% |

- **Close replaces the favicon.** Hovering anywhere on the tab swaps the 12px icon for a 12px X in the same slot, so width never changes. Hovering the slot fills it with muted. Active tabs do not show X at rest.
- Audio: when the page makes sound, a 16×16 button with a 12px Volume2 (or VolumeOff if muted) sits between icon and title. Click toggles mute. RT:1154-1178
- Pending: 6px dot in the text color at the icon's bottom right. RT:1147-1151
- **No loading spinner on tabs.** Loading shows only in the toolbar.
- Title: page title, else URL host, else "Browser" (also for a blank tab). RT:695-703

### Behavior
- Click activates. Shift-click selects a range from the active tab. Escape clears the selection. RT:1637-1650,1769-1774
- Middle-click closes. RT:1631-1636
- Drag to reorder: starts after 6px, horizontal only, moves the whole selection. RT:270,1004,1019-1025
- Closing the active tab selects the one that slides into its position (right neighbor), else the new last tab. Closing the last tab closes the panel. rightPanelStore.ts:693-713
- The last 20 closed views can be reopened. closedViewStore.ts:139-142
- Duplicate copies URL, profile, viewport, zoom and color scheme, and lands right after the source. preview/addBrowserSurface.ts:16-49

### Tab context menu (native NSMenu)
Duplicate · Mute tab / Unmute tab · Close (or "Close selected tabs") · Close others · Close to the right · Close all. No separators, no icons. Close others is disabled with one tab; Close to the right on the last tab. RT:1512-1579

### `+` menu
Menu style from section 7, 6px below, left aligned. Rows: Browser (B, submenu of profiles; clicking the row itself opens the default profile), Terminal T, Files F, Diff D, and others. A bare letter picks a row while it is open. RT:1370-1454,1503-1510,1858-1920. For a browser-only app only the Browser row applies.

---
## 4. Toolbar

Order, left to right (CR:98-301): **Back · Forward · Reload/Stop** (2px gaps) → profile badge (only when needed) → **URL field** (fills) → Annotate → Capture → Float → **More**. Row padding 8 left and right, gaps 4, vertically centered.

| Button | Lucide icon | Label | Notes |
|---|---|---|---|
| Back / Forward | ArrowLeft / ArrowRight | Back / Forward | disabled without history |
| Reload | RefreshCw | Refresh; "Stop" while loading | **The icon never becomes an X.** It spins while loading and a click stops. Disabled on a blank tab. CR:142-156 |
| Annotate | MousePointerClick | "Annotate elements, regions, and drawings" | active: secondary fill, primary icon |
| Capture | Camera | "Screenshot · Shift-click to record" | recording: secondary fill, destructive icon, 6px pulsing destructive dot, 2px from top right |
| Float | PictureInPicture2 | "Float preview over chat" | active: secondary fill, primary icon |
| More | MoreVertical | More | section 7 |

- Spin is linear, 1s per turn (Tailwind `animate-spin`), off with Reduce Motion. components/ui/refresh-icon.tsx:30-34
- Profile badge: shown when the tab's profile is not the default one. Outline badge, 18px tall, radius 4, 12px medium, max width 112, truncated. PV:1092-1109, components/ui/badge.tsx:19,30
- Mouse thumb buttons 3 and 4 go back and forward and do not steal focus. preview/thumbButtons.ts:3-19

### Loading bar
CR:302-307, CSS:2768-2801. Overlaid on the bottom edge of the 40px toolbar block, so it touches the top of the page.

| Property | Value |
|---|---|
| Size | 2px tall, full width scaled from the left, right end rounded |
| Color | primary, glow `0 0 6px 1px` in ring color |
| Start | opacity 1 at once, scaleX 0.04 → 0.90 over 5.3s, cubic-bezier(.1,.5,.2,1), then holds |
| Finish | scaleX → 1 in 150ms ease-out; opacity → 0 in 150ms ease-out after 220ms |
| Reduce Motion | static at 0.90, no transitions |

It is time-based, not real progress. "Loading" means the main frame only; late iframes are ignored on purpose (MGR:1239-1246). In WKWebView, do not drive it from `estimatedProgress` if you want the same feel.

---
## 5. URL field

### Look
CR:161-226, IG:8,24-25, IN:22-24,62-75

| State | Value |
|---|---|
| Geometry | 28px tall, radius 8, 1px border, fills the row |
| Text | 14px regular, 26px line, left aligned, 9px inside the border, ligatures off (CSS:1954-1957) |
| Rest | **transparent fill, transparent border**: plain text on the toolbar |
| Hover | muted @40% |
| Focus | background fill, 1px ring-color border, 3px **inset** ring at ring @24% |
| Disabled | opacity 0.64 |
| Placeholder | "Search or enter URL", placeholder color |

- No lock, favicon, scheme styling or progress inside the field.
- "Open in system browser" (ExternalLink 16px in a 24px button) sits at the right end, hidden until the field is hovered or the button is focused, 150ms fade. Removed while the field is focused. CR:201-225

### Behavior
| Event | Result |
|---|---|
| Unfocused | shows the page's **full raw URL**, updated live. No trimming of https://, www or path. Blank tab: empty. CR:167, PV:287 |
| Focus (click, Tab, ⌘L) | draft = current URL, then **select all**. CR:169-173 |
| Typing | edits the draft only; page navigation does not overwrite it |
| Enter | trim; empty does nothing; otherwise navigate, blur, and move focus to the page. CR:88-94, PV:354 |
| Escape | discard the draft, blur. CR:184-188 |
| Blur | discard the draft, show the live URL again |
| IME composing | Enter and Escape are ignored. CR:178-182 |

**There are no suggestions, autocomplete or history dropdown.** History only appears on the blank page (section 8). A suggestions list would be our addition.

### Address or search
`resolveAddressBarInput`, PRV:159-214, checked in this order on trimmed text:

1. Starts with `scheme://` or `http:/`: treat as an address.
2. Contains whitespace: search, unless it starts with a localhost name, or an IP **with a port**, followed by `/`, `?` or `#`.
3. Known non-web scheme (about, blob, chrome, data, file, ftp, javascript, mailto, sms, ssh, tel, view-source, ws, wss): error, no navigation.
4. Other `word:` prefix that is not `host:port`: search (`std::vector`).
5. Bare email: search, unless its host is loopback.
6. Has a port, or is localhost / `*.localhost` / IPv4 / [IPv6], or has a dot between non-empty parts: address.
7. Everything else: search.

Scheme added when missing: `http` for loopback (localhost, `*.localhost`, 127.0.0.1, 0.0.0.0, ::1), otherwise `https`. PRV:225-268. If an address fails to parse in steps 2 or 6, it becomes a search.

| Input (derived from the rules, not executed) | Result |
|---|---|
| `github.com`, `node.js` | https://… |
| `localhost:5173`, `app.localhost` | http://… |
| `foo:3000` | https://foo:3000 |
| `react hooks`, `react`, `a@b.com` | search |
| `mailto:a@b.com`, `about:blank` | error |

- Error toast: title "Could not open this address", body "Enter an http or https URL." PV:385-392
- Search engines: **DuckDuckGo default** `https://duckduckgo.com/?q=%s`; Google, Bing, Brave, Kagi, Ecosia, or a custom URL containing `%s`. PRV:111-118, packages/contracts/src/settings.ts:357. An invalid custom URL falls back to DuckDuckGo. PRV:148-157

---
## 6. Find bar
FB:58-112, PFB, IG:17,22-23,54-58

- Floats over the page: 12px from top and right, width min(352, page width − 24), height 36, radius 16.
- Fill: popover @83.6% with 12px blur (dark 16px). Border foreground @10%, @18% when focused. No focus ring.
- Left to right: input (text starts 15px in, 14px, placeholder "Find in page", max 200 characters) · count (12px tabular, min width 40, centered) · ChevronUp · ChevronDown · X. Round 24px ghost buttons, 16px icons, 2px gaps, 4px right padding.
- Count is `active/total`, e.g. `3/12`; `0/0` in destructive when nothing matches; empty with no query. Arrows are disabled without matches.
- Searches on every keystroke. Enter = next, Shift+Enter = previous, Escape = close from anywhere in the bar. Clearing the text stops the search.
- ⌘F while open refocuses and selects the text. Closing clears the page highlight and returns focus to the page. PV:466-478
- Unavailable on blank or failed pages: info toast "Find on page isn't available for this page". PV:466-470

---
## 7. More menu
MM:98-207. Right aligned, 6px below the button. No open/close animation.

**Menu style** (MENU:67-80,156,275,314,327,337; CSS:620-642)

| Part | Value |
|---|---|
| Popup | radius 8, padding 4, min width 160, popover @83.6% + blur 12 (dark 16), 1px border foreground @10% |
| Shadow | light `0 16px 40px -18px` black 55%; dark `0 18px 44px -18px` black 80% |
| Row | min height 28, padding 8×4, radius 4, 14/20 regular, gap 8, icons 16px muted @80% |
| Highlight / disabled | accent fill / opacity 0.64 |
| Shortcut | right aligned, 12px medium, muted-foreground, wide tracking (0.1em) |
| Label | 12px medium muted, padding 8×6 |
| Separator | 1px border color, 8px side and 4px vertical margins |
| Radio row, checked | foreground @8% fill, **no checkmark** |

| Row | Notes |
|---|---|
| Find on page ⌘F | hidden when unavailable |
| Hard reload | reload ignoring cache |
| Toggle DevTools | |
| Open separate preview window / Close separate preview window | |
| Show device toolbar / Hide device toolbar | |
| Appearance ▸ | System, Light, Dark (sets the page's color scheme) |
| separator | |
| Zoom | label left; right: − (outline 24px), `100%` (12px tabular muted, min width 48, centered), + (outline), reset (RotateCcw, ghost). Menu stays open |
| separator | |
| Profile: *name* | label, wraps, max width 256 |
| Clear cookies / Clear cache | current profile only, no confirmation |

### Zoom
- Steps: 25, 33, 50, 67, 75, 80, 90, **100**, 110, 125, 150, 175, 200, 250, 300, 400, 500%. MGR:132-136. In and out move one step and stop at the ends; reset = 100%. Zoom belongs to the tab, not the site.
- Indicator (ZI:5-45): pill at top 12, right 12; 12px medium; padding 10×4; popover @95%; border @70%. Appears only when zoom changes, holds 1500ms, 200ms ease-out fade with a 4px slide up.

### Page context menu (native, DW:761-875)
Reload | spelling suggestions (up to 5, else "No suggestions") | Copy Link | Copy Email Address | Copy Image | Cut · Copy · Paste · Select All. `|` marks separators; middle groups appear only when relevant. No Back/Forward, Open in New Tab, or Inspect.

### Device toolbar (DT:185-338)
38px, bottom border @70%, background @95% with blur, padding 6, gaps 2. "Dimensions" label (11px, only at width ≥560) · preset select (144 wide, 96 under 440) · width × height mono fields (56 wide, 52 under 360) · lock ratio · rotate · X at far right. Sizes 240 to 3840. Presets: iPhone SE 375×667, XR 414×896, 12 Pro 390×844, 14 Pro Max 430×932, Pixel 7 412×915, Galaxy S8+ 360×740, S20 Ultra 412×915, iPad Mini 768×1024, Air 820×1180, Pro 1024×1366, Surface Pro 7 912×1368, Surface Duo 540×720, Galaxy Z Fold 5 344×882, Asus Zenbook Fold 853×1280, Galaxy A51/71 412×914, Nest Hub 1024×600, Nest Hub Max 1280×800. packages/shared/src/previewViewport.ts:20-140

---
## 8. Blank tab page
ES:42-110

**Nothing to show:** centered column. A 36px icon tile (radius 6, card fill, 1px border, Globe 18px muted) with two copies behind it at 84% scale, rotated ∓10°. Title "No preview yet" 20/28 semibold. Body 14/20 muted: "Type a URL above, or run a dev script. Local servers this thread starts will show up here automatically." 48px padding, 24px gap. components/ui/empty.tsx:8,49,55-107

**Otherwise:** scrolling column, max width 576, padding 20×32, sections 24 apart.
- Section header: 16px icon (History or RadioTower) + "Recently used" / "Local servers", 14px medium muted, 8px gap, 12px above its list.
- List: radius 12, 1px border @70%, background fill, dividers @60%. components/ui/discovery-list.tsx:5
- Row: padding 12, gap 12, 28px favicon (radius 4), title 14/20 medium, second line 12/16 muted; 36px of text, 60px tall. Hover accent @40%; focus 2px inset ring. discovery-list.tsx:27-36, RU:31
- Recent row: title = page title, else `host+path+query`; second line = `address · relative time` (time only when untitled). Hover shows a 14px X at right 12 that removes the entry. RU:20-54
- **Up to 8 recents, newest first.** ES:36-40
- Server row: process name or "Listening"; second line `host:port`. Configured first, then by port. useDiscoveredLocalServers.ts:61-70. Footer 12px: "Select a live local server to open it in this browser tab."

### History rules (HS)
| Rule | Value |
|---|---|
| Ranking | **pure recency**, no visit counts. HS:95-120 |
| Recorded | only pages opened from the URL field or blank page. Links followed inside a page are **not** recorded. PV:379-414 |
| Limits | 50 entries per project, 20 projects; URL ≤2048 characters, title ≤512. HS:51-54 |
| Dedupe | same full URL, loopback hosts treated as `localhost`; a revisit moves it to the top. HS:81-120 |
| Privacy | user:password stripped; Incognito never recorded. HS:70, PV:376-377 |
| Titles | filled in when the page settles. HS:418-453 |

### Favicons
- Tab: captured icon **only if its origin matches the current page** → Google `t2.gstatic.com/faviconV2` at 32px (public hosts only) → Globe2 12px. An image error moves to the next source. RT:708-738, packages/shared/src/favicon.ts:75-86
- Blank page: stored icon → a small CSS "browser window" (28px, radius 4, three 3px dots in destructive/warning/success @80%, two 2px lines). FI:45-59, preview/BrowserMockup.tsx
- Capture: up to 8 candidates, 100 KB each, 5s total, stored as PNG; 40 kept, keyed by origin. Cleared on a cross-origin navigation. apps/desktop/src/preview/FaviconCapture.ts:4-14, browserFaviconLogic.ts:12, MGR:1289-1296
- The Google lookup sends each public hostname to Google. Worth a deliberate decision in our app.

---
## 9. Error page
UN:59-149. Replaces the page; background fill. Column max width 576, padding 32×64.

1. Icon 48px, muted-foreground @70%, 24px below: a document outline with a slash. viewBox 64, stroke 2.5: `M16 12 L48 12 L48 52 L16 52 Z`, `M22 22 L42 22 M22 30 L36 30 M22 38 L40 38`, `M52 8 L12 56` (round caps on the last two).
2. "This site can't be reached" 24px semibold, line height 1.25, 12px below.
3. "**host**: reason." 14px, line height 1.625, muted; host semibold foreground.
4. After "Details": box 24px below, radius 8, border, muted @40%, padding 16: "Try:" Checking your connection · Confirming the dev server is running · Checking the proxy and the firewall.
5. Error code, 32px below: 12px uppercase, tracking 0.025em, muted @70%.
6. Pinned to the bottom: left "Details"/"Hide details" (outline), right "Reload" (primary). 28px tall, radius 8, 14px medium.

| Chromium code | Reason | NSURLError (our mapping) |
|---|---|---|
| ERR_NAME_NOT_RESOLVED, ERR_NAME_RESOLUTION_FAILED | DNS address could not be found | -1003, -1006 |
| ERR_CONNECTION_REFUSED | Connection refused | -1004 |
| ERR_CONNECTION_RESET / CLOSED | Connection was reset / closed | -1005 |
| ERR_CONNECTION_TIMED_OUT, ERR_TIMED_OUT | Connection timed out | -1001 |
| ERR_INTERNET_DISCONNECTED | No internet connection | -1009 |
| ERR_CERT_AUTHORITY_INVALID | Certificate authority is not trusted | -1202, -1203 |
| ERR_CERT_COMMON_NAME_INVALID | Certificate hostname mismatch | -1202 |
| ERR_CERT_DATE_INVALID | Certificate is expired or not yet valid | -1201, -1204 |
| ERR_TOO_MANY_REDIRECTS | Too many redirects | -1007 |
| other / empty | the raw code / "Network error" | |

Source: preview/previewConstants.ts:5-20, errorCodeMessages.ts:7-15. The third column is mine, not T3's.

- Aborted loads (Chromium -3; NSURLErrorCancelled -999) and subframe failures are ignored. MGR:1467
- The URL field keeps the failed URL. Capture and Annotate are disabled.
- Unsaved changes: native dialog "Leave this page?" / "Changes you made may not be saved." Leave (default), Stay. MGR:1338-1362
- New windows: `target=_blank` and ⌘-click open a tab (⌘-click in the background); sized popups open a real window so sign-in works; about/data/file/javascript are denied. MGR:483-497,1782-1815

---
## 10. Command palette

### Window and motion

| Property | Value | Source |
|---|---|---|
| Width | 576 max, 16px side margins, centered | CMD:49-52 |
| Max height | 420; hugs content | CMD:49 |
| Top | max(min(25% of window, 90% − 420), 10%, 60) | CMD:52; titlebar 52 + 8 |
| Surface | background @80%, blur 12 saturate 1.14; dark blur 16 saturate 1.08 | CSS:152-154,189-190,584-608 |
| Radius / border | 16 / 1px: foreground @10%, dark white @8% | DLG:13, CSS:587-599 |
| Shadow light | `0 24px 64px -24px` black 65% | CSS:592 |
| Shadow dark | `0 24px 72px -20px` black 90% + 1px inset top highlight white 4% | CSS:600-602 |
| Backdrop | background @60% (dark @64%) + 4px blur over the whole window | CSS:610-618 |
| Open / close | opacity 0↔1 and scale .98↔1, 200ms ease-in-out; backdrop fades 200ms | DLG:2,11 |

Top examples: window height 900 → 225px; 1440 → 360px. The anchor is the **top edge**, so the box grows and shrinks downward as results change.

### Input row (48px)
CMD:189-209, AC:28-50, CPC:71-84. Padding 8×6 around a 36px borderless field. Search icon 16px, icon-muted @80%, about 18px from the popup's inner edge; text about 41px in, 14px. No border, fill or focus ring, and **no divider under it**. Placeholder "Search commands, projects, and threads..."; in a submenu "Search...", with the icon replaced by an ArrowLeft back button. CPL:914-928

### List
CPR:163-206,313-398, CMD:273-289, AC:128,149, components/ui/picker-row-content.tsx

| Part | Value |
|---|---|
| List padding | 8 on all sides; scrolls with 24px fades at the clipped edges |
| Group label | 28px: 12/16 medium muted, padding 8×6; +6px above every group but the first |
| Row | padding 8×6, radius 8, gap 8. **32px** one line, **48px** with a second line |
| Icon | 16px, icon-muted, then 8px gap |
| Title | 14/20 regular foreground, truncates |
| Inline description | after the title, 12px muted @70%, max 45% of the row |
| Second line | 12/16 muted @70% |
| Timestamp | right, 12px tabular muted @70%, min width 48 |
| Submenu | ChevronRight 16px at right, muted @70% |
| Selected | light: accent #f4f4f5; dark: foreground @8% |
| Hover | no separate style: **hover moves the selection** |
| Disabled | opacity 0.64, skipped by the keyboard |

- Key caps: one per key (`⌘` `⇧` `N`), 20px tall, min width 20, padding 4, radius 4, foreground @7%, 12px medium muted, 4px apart. KBD:16-19, CMD:297-307
- Matched letters are **not** highlighted in titles. Only a second-line match hint or message excerpt shows the match in semibold foreground. components/ThreadSearchMatch.tsx:22-48

### Footer (41px)
CMD:309-320, CPC:96-129. 1px top border foreground @7%, fill foreground @2.5%, padding 16×10, 14px medium muted, 12px gaps. Caps here are foreground @8% with foreground text.
`↑` `↓` Navigate · `Enter` Select · `Esc` Close. In a submenu: adds `Backspace` Back, and Esc reads Back. Right side: "Searching messages…" (12px) while pending.

### Empty state
Centered 14px muted, 40px vertical padding: "No matching commands, projects, or threads." or "No matching actions." CPR:50-61

### Groups
- Empty query: **Actions**, then **Recent Threads** (12, last used first, current one left out). CPL:50,893-912; CP:1206-1218
- Typing: Actions, Suggestions (submenu options, e.g. "Change theme: Dracula"), Threads, Projects, Settings, In messages. CPL:670-698
- Starting with `>` limits the search to Actions. CPL:648-662
- For the browser: Actions / Open Tabs / History / Bookmarks would fit these slots (our choice, not T3's).

### Ranking (PS)
Each query word is scored against the title and the hidden keywords; **every word must match** (filler words such as "the" and "of" are optional).

| Match | Score | Source |
|---|---|---|
| Whole word | 1.0 | PS:459,720 |
| Start of a word | 0.7 + 0.2 × typed/word length | PS:726 |
| Words typed together ("vscode") | 0.6, title only | PS:466 |
| One typo | 0.45, only from 3 letters | PS:463,796 |
| Middle of a word | 0.3, **thread titles only**, from 4 letters | PS:462,732,2411 |

1. Item score = average over words. +0.5 if the title equals the query, +0.25 if a multi-word query appears in it intact. PS:1290-1299
2. Keywords weigh 0.6. Queries under 4 letters must equal a keyword in full, at weight 0.8. PS:2917,2923-2937
3. **Typos are tried only if nothing matched strongly** in the first pass. PS:2882-2885
4. Classes: exact title 3, ≥0.7 → 2, ≥0.4 → 1, else 0. PS:2731-2733
5. Groups sort by their best item's class; ties keep the order above. Inside a group: class, past picks, whole words, score, original order. PS:2755-2791,2887
6. Threads multiply the score by use, capped at 2.5: `1 + recency + 0.5·log2(1+opens) ± 0.15 pinned/settled`, with a 14-day half-life. PS:1938,2038-2065. This suits history and tab ranking.
7. Limits: 20 threads; 3 per other group once threads match. PS:2721-2724, CPL:731-736

### Keyboard and focus

| Key | Action |
|---|---|
| ⌘K | open; again closes. CPL:160-163 |
| ↑ ↓ | move; keeps 24px of context visible; reaching the first item scrolls to the top. CPR:94-108 |
| Enter / click | run and close; on a submenu, go in. CP:3425-3437 |
| Esc | submenu: back one level. Otherwise closes, **even with text typed**. Held-key repeats ignored. CP:372-392 |
| Backspace on empty | submenu: back one level. CP:3346-3357 |
| Shift+Home / End | select text, not list movement |
| Backdrop press | closes on mouse down. CP:455-457 |

- The first row is always selected at the root and after each keystroke. Entering a submenu starts with nothing selected; ↓ or the mouse picks the first. CP:3107,3390-3408
- Going back restores the parent's query. CPL:322-325
- Focus goes to the input on open and returns to where it was on close, unless the command navigated. commandPaletteStore.ts:43-53
- Open menus close when the palette opens. CMD:78-88

---
## 11. Default shortcuts (macOS)

Rules are read bottom to top: the **last** matching rule wins (apps/web/src/keybindings.ts:284). Source: KB:63-192. `packages/contracts` holds only the types.

| Keys | Command | When |
|---|---|---|
| ⌘L | Focus URL | browser focused |
| ⌘R | Refresh | browser focused |
| ⌘F | Find on page | browser focused |
| ⌘= , ⌘+ | Zoom in | browser focused |
| ⌘- | Zoom out | browser focused |
| ⌘0 | Reset zoom | browser focused |
| ⌘⇧J | Toggle browser | always |
| ⌘T | New tab menu (then B) | panel open, not in terminal |
| ⌘W | Close tab, or the selected tabs | not in terminal |
| ⌘⇧T | Reopen closed | always |
| ⌘⌥B | Toggle right panel | always |
| ⌘⌥E | Maximize right panel | always |
| ⌘K | Command palette | not in terminal |
| ⌘P | File picker | not in terminal |
| ⌘⇧F | Project search | not in terminal |
| ⌘B | Toggle sidebar | always |
| ⌘[ , ⌘] | **App** history back / forward, not the page | not in terminal |
| ⌘1 to ⌘9 | Jump to **thread**, not tab | desktop |
| ⌘⇧[ , ⌘⇧] | Previous / next **thread** | always |
| ⌃Tab , ⌃⇧Tab | Next / previous **thread** | desktop |
| F6 , ⇧F6 (also with ⌘) | Next / previous workspace area | always |
| ⌘⌥A , ⌘⌥⇧A | Theme picker / cycle appearance | not in terminal |

**Gaps in T3 Code to decide on:** no default key for page back/forward, the page's hard reload, the page's DevTools, or switching browser tabs.
- The macOS menu bar has ⌘R Reload, ⇧⌘R Force Reload, ⌥⌘I Toggle Developer Tools, ⌘0 / ⌘= / ⌘- zoom, ⌘, Settings and ⇧⌘V Paste as Text, but the View items act on the **T3 app itself**, not the web page. File > Close Window has no shortcut because ⌘W belongs to tabs. ⌘K is not in the menu. apps/desktop/src/window/DesktopApplicationMenu.ts:280-283,313-326,345-349,367-440. In our app these keys should act on the page.

- Labels print in the order ⌃⌥⇧⌘ + key. apps/web/src/keybindings.ts:369-393
- When the web page has focus, only ⌘L, ⌘R, ⌘F, zoom, ⌘T, ⌘W, ⌘B, ⌘⌥B, ⌘⌥E, F6 and copy reference are passed to the app. ⌘K is not on that list. components/ReopenClosedViewShortcut.tsx:67-81; ⌘R handled in MGR:1712. Ours should make ⌘K work from anywhere.
- **Find and zoom go to the page first**; the app acts only if the page did not handle them (so Google Docs keeps its own ⌘F). ⌘L, ⌘T and ⌘W are taken before the page sees them. MGR:426-431,1692-1736

---
## 12. UNSURE

1. Stock Tailwind values (see top) are from knowledge; the package is not in the clone.
2. URL field right padding when the external-link button shows: 6 or 8px, two rules compete (IG:8).
3. Palette icon and text x-offsets (18 and 41) are added up from nested padding, not measured. Same for the 48, 41 and 60px heights.
4. Whether ↑ on the first palette row wraps to the last: Base UI default, not set in this repo.
5. Whether ⌘K works in T3 Code while a web page has focus. It is in neither the forwarded list nor the app menu, so it looks like it does not, but I did not run it.
6. Whether opening a new blank tab focuses the URL field. It is marked as the area's default focus target (CR:192), but I found no explicit focus call.
7. Trackpad swipe back/forward inside a page: not traced.
8. Custom themes can override most colors here (CSS:1532-1579). Only the default theme is covered.
