# 02 Window shell and sidebar

Source: t3code @ 694b469. All px assume the defaults: interface font 16px (1rem), app zoom 1, contrast 100, no custom theme, sidebar expanded, window at least 768px wide.

Path shorthand used in citations:

| Short | File |
|---|---|
| DW | apps/desktop/src/window/DesktopWindow.ts |
| CSS | apps/web/src/index.css |
| ASL | apps/web/src/components/AppSidebarLayout.tsx |
| UI | apps/web/src/components/ui/sidebar.tsx |
| SB | apps/web/src/components/Sidebar.tsx |
| CH | apps/web/src/components/sidebar/SidebarChrome.tsx |
| HD | apps/web/src/components/sidebar/SidebarThreadHeader.tsx |
| ROW | apps/web/src/components/sidebar/SidebarThreadRow.tsx |
| FOLD | apps/web/src/components/sidebar/SidebarProjectFolderHeader.tsx |
| GRP | apps/web/src/components/sidebar/SidebarThreadGroup.tsx |
| MARK | apps/web/src/components/sidebar/SidebarListMarkers.tsx |
| BTN | apps/web/src/components/ui/button.tsx |
| SET | packages/contracts/src/settings.ts |
| KEYS | packages/shared/src/keybindings.ts |

Labels: **COMPUTED** = I did the arithmetic from cited values. **UNSURE** = inferred or not resolved. **PROPOSAL** = my suggestion for the browser, not in T3.

Tailwind numbers come from tailwindcss 4.3.3 `theme.css`, the version pinned in T3's pnpm-lock.yaml:14779. I read it from another local project because the clone has no node_modules.

---

## 1. Window

| Option | macOS value | Source |
|---|---|---|
| Default size | 1100 x 780 | apps/desktop/src/settings/DesktopAppSettings.ts:73-76 |
| Minimum size | 400 x 360 | DesktopAppSettings.ts:62-65, used DW:608-609 |
| Title bar style | `hiddenInset` (no title bar; content fills the window) | DW:443 |
| Traffic lights | x 16, y 19 for the top-left of the close button. y = 52/2 - 7 | DW:444-447, 76-77 |
| Vibrancy / visual effect | none. No `vibrancy` or `visualEffectState` in apps/desktop/src | searched |
| Window background | light `#ffffff`, dark `#000000` (behind the page, seen before first paint) | DW:190-192, 613 |
| Shown when | created hidden, revealed after content is ready | DW:610 |
| Saved bounds | position, size and maximized state, 500ms after the last change | DW:108, 675-701 |
| Scroll bounce | on | DW:619 |
| App zoom | step 0.5 zoom level. Traffic light y is recalculated so they stay centered in the zoomed 52px bar; the 90px inset is divided by the zoom | DW:94-103, 560-567; apps/desktop/src/preload.ts:51-61 |

Traffic lights are 14px with 23px between left edges (measured on this Mac, macOS 26.7.1, default titled window). So they cover x 16-76, y 19-33. **COMPUTED**

There is no translucency anywhere in the shell. Sidebar and content are opaque, with a faint noise texture (section 3).

---

## 2. Layout

| Part | Value | Source |
|---|---|---|
| Arrangement | sidebar flush left, content flush right. No inset, no rounded content card, no gap, no shadow | default `variant="sidebar"` UI:302; ASL:489-510 does not override |
| Divider | 1px right border, drawn inside the sidebar's width | UI:427 (`border-r`) |
| Usable sidebar width | width - 1. At 256: 255 | **COMPUTED** |
| Top bar height | 52, for both sidebar header and content header | CSS:156; CH:70; ChatView.tsx:4205 |
| Content header | padding 0 20, no bottom border in the thread view | ChatView.tsx:4201-4205 |
| Content fill | light `#fcfcfc`, dark `#000000` | UI:782, CSS:1311, 1392 |
| Collapsed: content header left padding | 130 (90 + 28 + 12) so it clears the lights and toggle | apps/web/src/workspaceTitlebar.ts:4; UI:262-263; CSS:159, 181 |
| Collapsed, full screen | left padding 50 (10 + 28 + 12) | **COMPUTED** from CSS:161-164, ASL:466-470 |

The `inset`/`floating` variants (8px margin, 12px radius) exist in UI:425-426, 783 but the app does not use them for the main window.

### Sidebar width

| Rule | Value | Source |
|---|---|---|
| Default | 256 | threadSidebarWidth.ts:2 |
| Hard minimum | 208 (13rem) | threadSidebarWidth.ts:3-4 |
| Real minimum | max(208, header content width). The header is about 257 wide, see below | threadSidebarWidth.ts:8-17; CH:104-129 |
| Maximum | window width - 640 | threadSidebarWidth.ts:5, 19-24 |
| Growing is refused | if content would drop under 640 | ASL:500-502 |
| Persisted | yes, on release | UI:482-496 |
| Double-click the edge | resets to 256 | ASL:454-461, 509 |

**COMPUTED, matters:** the header row needs 130 + 53.9 ("T3 Code" mark) + 4 + 56 (back/forward) + 12 + 1 = 256.9, so T3's working minimum on macOS is about 257 and the default is already at the floor. The mark was measured with the system font at 14px medium, so allow 1px either way. A browser without the wordmark can use 208.

### Resize and collapse

| Behavior | Value | Source |
|---|---|---|
| Drag strip | 16 wide, full height, centered on the divider. Cursor `col-resize` | UI:720, 723-725 |
| Hover mark | 2px line at the divider in the sidebar border color. Nothing at rest | UI:720 |
| Drag starts counting | after 2px | apps/web/src/hooks/useResizeDrag.ts:44 |
| Drag to collapse | pointer width below 25% of the minimum (52 at 208, 64 at 257). Between that and the minimum it stays at the minimum | UI:37, 646-652 |
| During drag | no transition, width follows once per frame. Dragging back out re-opens before release | UI:622-669; apps/web/src/hooks/useResizeDrag.ts:116-127 |
| Cancel | window losing focus mid-drag drops the change | useResizeDrag.ts:98, UI:645 |
| Toggle | Cmd+B or the toggle button | KEYS:64 |
| Collapsed form | slides fully off the left edge, content fills the window. No icon rail | ASL:491 (`offcanvas`), UI:410, 423 |
| Animation | **0ms by default, so it snaps.** Setting allows 0-400ms | SET:187, 178-179 |
| If animated | sidebar `left` and the gap `width` together, `cubic-bezier(0,0,.2,1)`. Off with reduced motion | UI:409, 421; apps/web/src/panelAnimations.ts:35-43; theme.css:435 |
| Edge handle when collapsed | hover zone x 8-24, 64 tall, vertically centered. Shows an 8 x 64 bar, radius 6, border color. Click opens; drag past 48px opens | UI:498-583 |
| Focus | leaving a collapsing sidebar, focus moves to the toggle | UI:143-154 |
| Under 768px wide | sidebar becomes an overlay sheet, width = window - 12 | UI:34, 127, 337-392 |

---

## 3. Colors

Converted with an OKLCH to sRGB script, checked against pure red (`#ff0000`), white, and Tailwind blue-500 (`#2b7fff`).

"On bg" is the alpha color flattened on the sidebar fill.

| Token | Light | Dark | Source |
|---|---|---|---|
| Sidebar fill | `#fafafa` (zinc-50, oklch 98.5% 0 0) | `#000000` | CSS:1451, 1464, 1472 |
| Text | `#18181b` (zinc-900) | `#f1f3f7` | CSS:1452, 1463 |
| Muted text | `#71717b` (zinc-500) | `#a3a3a3` | CSS:1453, 1469 |
| Secondary label (row metadata) | `#71717b` | `#8f8f8f` | CSS:1332, 1482 |
| Header/footer/search icons | `#86858e` (muted 85% + fill) | `#8b8b8b` | CSS:138-142 (resolved at :root) |
| Icon muted (chevrons in groups, branch) | `#71717b` | `#a1a1a1` | CSS:1333, 1403 |
| Divider and borders | `#e4e4e7` (zinc-200) | white 8%, on bg `#141414` | CSS:1449, 1470 |
| Row hover | `#fcfcfc` (zinc-25) | `#f1f3f7` 8%, on bg `#131314` | CSS:1455, 1476 |
| Row pressed / **open row** | `#ffffff` | `#f1f3f7` 11%, on bg `#1b1b1b` | CSS:1456, 1477 |
| Multi-selected row | `#ffffff` | `#f1f3f7` 7%, on bg `#111111` | CSS:1457, 1478 |
| Open/selected hairline | 1px inset, `#e4e4e7` at 70% | none | ROW:1314-1316 |
| Focus ring | 2px inset `#1b4ed8` (oklch .488 .217 264) | 2px inset `#346bf1` (oklch .571 .21 264) | CSS:1325, 1349, 1399 |
| Working / info text | `#1447e6` | `#51a2ff` | CSS:1352, 1414 |
| Done / success text | `#007a55` | `#00d492` | CSS:1363, 1422 |
| Warning text | `#bb4d00` | `#ffb900` | CSS:1365, 1423 |
| Error text | `#c10007` | `#ff6467` | CSS:1343, 1409 |
| Input / needs you text | `#4f39f6` | `#a3b3ff` | ROW:770, 779 |
| Dots: info, success, warning | `#2b7fff`, `#00bc7d`, `#fe9a00` | same | CSS:1351, 1362, 1364 |
| Dot: error | `#fb2c36` | `#fb414a` | CSS:1342, 1408 |

In light mode hover is almost invisible (`#fcfcfc` on `#fafafa`); the open row reads by its white fill plus hairline. In dark mode the fills do the work and there is no hairline.

**Grain:** a 256 x 256 tiled fractal noise (baseFrequency .9, 4 octaves) at 3.5% opacity sits on the sidebar and content fills, behind content. CSS:2020-2021, 1293-1297. Pre-render it to a tile. Subtle enough to add last.

**Text rendering:** system font (`-apple-system`), grayscale antialiasing on by default. CSS:211-212; SET:570; apps/web/src/appearanceFonts.ts:110-114.

**Type sizes:** `sm` 14/20, `xs` 12/16, `2xs` 11/16. Weights: 400 and 500 only. theme.css:347-350; CSS:223-224.

**Icons:** lucide, stroke 1.75 on the 24 grid. CSS:1962-1964. At 16px that draws about 1.17px. **COMPUTED**

---

## 4. Header (y 0-52)

```
x: 0   16              76   90      118   130         184 188   216   244  255|256
   |    (o) (o) (o)          [toggle ]     T3 Code      [ <- ] [ -> ]        |border
   |    14px lights          28x28         14px/500     28x28  28x28         |
y center = 26 for everything
```
Brand and arrow x values are **COMPUTED** (mark width measured, 1px tolerance).

| Part | Value | Source |
|---|---|---|
| Drag region | whole 52px header; buttons and links excluded. Off in full screen | CH:71; CSS:2079-2121 |
| Footer | its button row is also a drag region | CH:355 |
| Toggle | x 90, 28 x 28, radius 8, icon 16 (`panel-left-close` open, `panel-left` closed) | ASL:72, 394, 402-409; CSS:181; UI:456, 470 |
| Toggle position | fixed to the window, so it does not move when the sidebar closes | ASL:394 |
| Toggle in full screen | x 10 | CSS:161-163, ASL:466-470 |
| Back / forward | 28 x 28, icon 14 (`arrow-left`, `arrow-right`), no gap between | CH:86-89, 158, 170 |
| Brand to arrows gap | 4 | CH:83 |
| Right padding | 12 | CH:70 |
| Brand text | "T3" wordmark in text color, "Code" muted, 14/500, letter spacing -0.35, gap 4 | CH:200-210 |
| Icon color | muted (`#71717b` / `#a3a3a3`) | BTN:61 |
| Hover | fill light `#f4f4f5`, dark `#191a1d` inside the sidebar | BTN:61; CSS:1445, 1466 |
| Pressed | scales to 0.97, 150ms `cubic-bezier(.4,0,.2,1)` | BTN:12; theme.css:492-493 |
| Disabled | 64% opacity, no pointer events | BTN:12 |
| Tooltips | 600ms delay, below, with the shortcut in brackets | shared-tooltip.tsx:35; CH:162-168 |

The toggle sits outside the sidebar element, so its hover fill uses the root accent: light `#f4f4f5`, dark white 4%. CSS:1340, 1404.

**Stage backdrop:** dev and nightly builds paint an 80px tall artwork behind the header, faded out by 92%. Release builds show none, so skip it. SidebarStageBackdrop.tsx:14-25, 60; CSS:703-724.

---

## 5. Search and toolbar row (y 60-92)

8px padding on all sides, fixed above the scrolling list. UI:856; SB:3783-3862.

```
x: 8                              187 191      219      247 255
   [ (search16)  Search           ]   [filter ][ new   ]
    8 pad, gap 8, text at x 40    gap4  28x28    28x28     row height 32
```

| Part | Value | Source |
|---|---|---|
| Search field | height 32, padding 0 8, gap 8, radius 6, no border, no fill | HD:67 |
| Icon / text | 16 / 14, weight 500, muted; placeholder "Search" | HD:67-68, 152; UI:769 |
| Hover | row hover fill, text goes to full color | HD:67 |
| Focus | row hover fill + 1px inset ring at 70% of ring color | HD:67 |
| Clear button (while typing) | 20 x 20, radius 4, `x` 12 | HD:79-93; BTN:26 |
| Filter button | 28 x 28, radius 8, `list-filter` 16; shows the project icon when filtered | SidebarProjectScopeMenu.tsx:284-314 |
| New thread | 28 x 28, `square-pen` 16 | HD:97-117, 189; UI:889 |
| Icon buttons hover / press | row hover / row pressed fill | UI:889 |
| Filtered dot | 6px, warning color, 4px from top right, 2px ring in sidebar color | SidebarProjectScopeMenu.tsx:315-319 |

---

## 6. List frame

| Part | Value | Source |
|---|---|---|
| List starts | y 100 (52 + 8 + 32 + 8); no top padding of its own | UI:826, 840 |
| Side / bottom padding | 8 / 8. Row width at 256: 239 | UI:856; CSS:136; **COMPUTED** |
| Gap between items | 1 | SB:4023 |
| Scrollbar | hidden | UI:828 |
| Edge fade | content fades over 12px at top and bottom, only when there is more to scroll | UI:829-834; apps/web/src/components/ui/scroll-area.tsx:71-74 |
| Drag auto-scroll | outer 5% of the height | SB:1004 |

**Order, top to bottom:** unsent drafts, pinned, active, Working shelf, Snoozed shelf, Settled shelf. SB:4175-4449.
**There is no visible "Pinned" heading at rest.** Pinned rows sit first and carry a pin icon; the headings appear only while dragging. SB:4341-4362.
**Shelves stick to the bottom:** the first shelf takes the leftover height. SB:4386, 4401, 4417. All three start closed. SB:571-586.

---

## 7. Row types

All rows: radius 6, pointer cursor, text not selectable, 2px inset focus ring on keyboard focus only (ROW:1309). Folder headers use radius 8 (FOLD:140).

| Row | Height | Pitch | Left pad | Right pad | Gap | Icon | Text | Source |
|---|---|---|---|---|---|---|---|---|
| **Card** (default thread, 3 lines) | 78 | 83 | 10 | 10 | 6 | 16 | see 7a | ROW:599-613, 2183, 2218-2225 |
| Card, 2 lines | 60 | 65 | 10 | 10 | 6 | 16 | see 7a | ROW:608 |
| **Slim** (settled, snoozed) | 36 | 37 | 10 | 10 | 10 | 16 | 14/20 | ROW:1973 |
| **Folder header** (project) | 32 | 33 + 8 above | 10 | 10 | 10 | 16 | 14/500, text 90% | FOLD:96, 140-156 |
| **Folder thread**, one line | 36 | 37 | 36 | 10 | 10 | none | 14 | ROW:1973-1975 |
| Folder thread, two lines | 54 | 55 | 36 | 10 | 10 | none | 14 + 12 | ROW:1895, 1972 |
| **Group heading** | 36 (32 fill, 4 above) | 37 | 6 | 10 | 8 | chevron 12 + optional 16 | 14/500 | GRP:353, 395-404 |
| Group member | 36, or 54 with a second line | +1 | 20 + 12 | 10 | 10 | 16 | 14 | ROW:1920, 1972-1975 |
| Shelf header | 32 | 33 | 2 + 8 | 8 + 2 | 8 | chevron 12 right | 12/500 muted | MARK:133; collapsible-section-header.tsx:25-45 |
| "Show N more" | 36 | 37 | 10 | 10 | 10 | chevron-down 16 | 14/400 muted | SB:419-420, 4311-4334 |
| Draft | same as a 3 line card, min 60 | | 10 | 10 | 6 | pen 12 + 16 | see 7f | SidebarDraftBlock.tsx:48-70, 221-293 |
| Search result | min 36 | 37 | 10 | 10 | 10 | 16 | 14 | ROW:2526 |

Which layout is the default matters: **T3 ships the flat card list.** Project folders are the off-by-default "boring sidebar" setting, one-line rows inside it. SET:609-612; SB:4057-4065.

### 7a. Card

```
<------------------------- 239 ------------------------->
+-------------------------------------------------------+  y 0   radius 6
|  8 top padding                                        |
|10 [16 icon] 6 [pin12] 6 Project name  ....  2h        |  y 8   line 20   12/400, time 12
|  4                                                    |
|10 Thread title, one line, ends in an ellipsis...      |  y 32  line 20   14/500 or 400
|  2                                                    |
|10 [14 machine] host        [term] [PR] [issue] [14 ai]|  y 54  line 16   12/400
|  8 bottom padding                                     |
+-------------------------------------------------------+  y 78
2 above + 2 below + 1 list gap = 5 visible gap between cards
```
ROW:2216-2357, 1855-1869; default line contents packages/shared/src/sidebarRowLayout.ts `DEFAULT_STORED_SIDEBAR_ROW_LAYOUT`.

The third line disappears when it only has the provider icon. That icon then moves to the end of the title line and the card is 60 tall. packages/client-runtime/src/threadRowLayout.ts:268-304.

### 7b. Title styles

| State | Weight | Light | Dark | Source |
|---|---|---|---|---|
| Open, selected, unread, needs input | 500 | `#18181b` | `#f1f3f7` | ROW:1407, 1417 |
| Read and idle, or working ("receded") | 400 | text 75%, `#505053` | text 75%, `#b5b6b9` | ROW:1407, 1414 |
| Receded + hover or focus | 400 | full color | full color | ROW:1414 |
| Failed, already seen | 500 | text 95% | text 95%, `#e5e7eb` | ROW:1415-1416 |
| Slim (settled) at rest | 400 | `#71717b` | `#8f8f8f` | ROW:1312, 1422 |

Receding rule: threadStatus.ts:121-143. The whole row also drops to 70% opacity while working and receded, back to 100% on hover. ROW:1325-1327.

### 7c. Row fills

| State | Fill | Extra | Source |
|---|---|---|---|
| Rest | none | | ROW:1324 |
| Hover | row hover | instant, no fade | ROW:1323-1324 |
| Open | row pressed/active color | light: 1px inset hairline | ROW:1313-1314 |
| Multi-selected | row selected color | light: 1px inset hairline | ROW:1315-1316 |
| Has unsent draft | amber `#fe9a00` at 4%, hover 8% | | ROW:593, 1317-1321 |
| File dragged over | row hover | 1px inset ring, primary 70% | ROW:1328-1329 |
| Lifted (dragging) | sidebar fill + active color | shadow `0 10px 15px -3px` and `0 4px 6px -4px`, black 10% | ROW:1330-1331; theme.css:410 |

Open wins over selected, selected wins over draft.

### 7d. Right slot: status, time, hover actions

At rest the slot shows a status or a relative time, 12px, tabular digits. On row hover it is swapped for the actions; the text takes no space and the title reflows. ROW:2248-2336.

| Status | Icon (14px, filled unless noted) | Text | Color | Source |
|---|---|---|---|---|
| Working | dashed circle (outline) | "Working" + running time | info | ROW:710, 743-753 |
| Waiting | dot in dashed circle (outline) | "Waiting" | muted | ROW:711, 754-759 |
| Approval | shield alert | "Approval" | warning | ROW:715, 760-765 |
| Input | circle help | "Input" | indigo | ROW:712, 766-771 |
| Failed | circle alert | "Failed" | error | ROW:716, 793-798 |
| Done, unread | circle check | "Done" | success | ROW:717, 805-810 |
| Offline / connecting | unplug (outline) | label | muted | ROW:709, 830-840 |

Icon to label gap 4, weight 500, icon raised 0.5px. ROW:728, 863.

| Hover action | Card | Slim / folder | Source |
|---|---|---|---|
| Discard draft | `x` 14, padding 0 6 | not shown | ROW:2284-2302 |
| Snooze | `clock` 12, padding 0 6 | same | ROW:522-538 |
| Settle | `check` 14 + "Settle", gap 4, padding 0 6, pulled 4px right | `check` 12 only, padding 0 8, pulled 8px right | ROW:2313-2334, 2140-2160 |
| Un-settle (settled rows) | | `undo-2` 14, padding 0 6, pulled 4px right | ROW:2097-2119 |

Actions have no fill. They are muted and go to full text color on their own hover. On cards the swap is instant; slim and folder rows fade opacity over 150ms. ROW:2280, 2039, 2123.

**Pin icon:** 12px, muted at 65%, after the project icon on cards and before the right slot on one-line rows. Hovering it shows `pin-off` and clicking unpins. ROW:1516-1551, 2241, 2017.

**Dimmed icon:** on slim rows the project icon is 40% opacity and grayscale, full color on hover, over 150ms. ROW:267-268, 1989-1996.

**Number hint:** holding Cmd for 200ms shows a key badge on the first nine rows: 20 tall, min 20 wide, padding 0 4, radius 4, text color at 7% fill, 12/500 muted. It covers the slot without moving anything. Sidebar.logic.ts:80, 963-1005; kbd.tsx; ROW:221-232.

### 7e. Folder header (project)

```
<------------------------- 239 ------------------------->
|10 [16 icon] 10 Project name..........  [dot6] 12 [v12] 10|   height 32, radius 8
```

| Part | Value | Source |
|---|---|---|
| Chevron | 12, `chevron-down`, turns -90 degrees when closed, 150ms | FOLD:192-198 |
| Count | 12px tabular, only when closed and threads are hidden | FOLD:92, 186-190 |
| Status dot | 6px circle: warning (needs you), error, success (done), info (working). Only for hidden threads | FOLD:22-27, 173-177 |
| Pin | 12, muted | FOLD:166-172 |
| Hover | row hover fill; count hides, a 24 x 24 `plus` (icon 14) appears with its right edge 24 from the row's right | FOLD:181-222; BTN:33 |
| Preview | first 6 threads, then "Show N more" / "Show less" | threadListLayout.ts:476; SB:4305-4334 |
| Reorder | only with manual project order. Target gets hover fill + 1px inset primary ring at 70%. No insertion line | FOLD:103, 130, 140; SB:4294 |

Child titles start at x 36, lined up with the folder name. ROW:1974-1975.

### 7f. Group heading and members (threads the user grouped)

| Part | Value | Source |
|---|---|---|
| Heading text | full color if the open thread is inside, else 75% | GRP:396-398 |
| Right side | member count, or the most urgent status icon when closed. On hover a 24 x 24 `ellipsis` menu replaces it | GRP:437-488 |
| Connector | 1px line at x 12 from the row's left, 8 wide elbow, 4px corner, meets the title's middle. 20% text color, 40% if the open thread is in the group | ROW:1930-1947 |
| Tint | off by default. 8% light, 10% dark of the group color | SET:646; projectIconColors.ts |

Draft row: line 1 is pen 12 (warning color), project icon 16, project name 12/500, `x` 12 on hover; line 2 is the text at 14/500, 90%. A 1px divider follows the drafts: 10px side margins, 6px above and below, border color at 60%. SidebarDraftBlock.tsx:246-292, 430-434.

---

## 8. Footer

```
x: 8        40 44       76 80      112 116     148
   [settings ] [ PRs     ] [ issues  ] [ usage   ]   ... undo text, update pill
    32x32 each, gap 4, icon 16, radius 8
```

| Part | Value | Source |
|---|---|---|
| Padding | 4 top, 8 sides, 8 bottom. Total height 44 | UI:807, **COMPUTED** |
| Border above | none | UI:807 |
| Buttons | 32 x 32, icon 16, sidebar icon color. Hover: row hover fill, icon full color | UI:889, 899; CH:229 |
| Alert dot on Settings | 8px, warning, 4px from top right, 2px ring in sidebar color | CH:302-307 |
| On a settings-type page | one full-width "Back" row: height 32, padding 0 10, gap 8, `arrow-left` 16, 14/500 | CH:287-295; UI:898 |
| Undo notice | "Settled, Undo" at 11px in the free space, 200ms fade | SidebarThreadUndoNotice.tsx:73-101 |

Settings has its own nav, 240 wide with a 1px right border. SettingsSidebarNav.tsx:327.

---

## 9. Drag and drop

| Behavior | Value | Source |
|---|---|---|
| Starts after | 6px of movement, primary button. Escape, window blur or resize cancels | SB:1001; Sidebar.pointer.ts:41-56, 125-130 |
| Lifted row | stays in the list column, keeps its width, z above others, fill and shadow from 7c | ROW:1330-1331, 2184 |
| Other rows | slide open to show the real drop position, 200ms. Easing is dnd-kit's default, **UNSURE** (believed `ease`; package not in the clone) | CSS:2803-2804 |
| Section labels | "Pinned" and "Active" appear while dragging: 24 tall, 12/500, text 80%, with a 1px rule at 25%. The target turns primary, rule at 50% | MARK:78-111 |
| Empty section | dashed box: 36 tall, radius 6, text 25% border. As target: primary 40% border, primary 5% fill, primary text | MARK:64-72 |
| What a drop does | badge in the lifted row's right slot: "Pin", "Unpin", "Settle", "Un-settle", "Wake". 20 tall, radius 4, 11/500, primary 10% fill, primary 40% border, icon 12 | ROW:1357-1365, 675-706 |
| Dragged out of the list | a ghost follows at +12,+12: max 288 wide, radius 8, 1px border, padding 8 12, 14px, large shadow, "+N" for several | ThreadContextDragGhost.tsx:12-25; SB:2162-2166 |
| Folders from Finder | overlay inset 6: sidebar fill at 90%, 1px primary ring at 70%, radius 8, folder-plus 20 | SidebarFolderDrop.tsx:127-137 |

**List changes without a drag:** moved rows slide, new rows fade in and removed rows fade out, all 150ms `ease-out`, travel up to 40px. Skipped above 40 fading rows or with reduced motion. Sidebar.motion.ts:1-4, 77-126, 261-295. This one is on by default, unlike the sidebar slide.

**Moved row protection:** for 500ms after something else moves a row, presses on it are ignored, so a click never lands on the wrong row. Sidebar.shiftGuard.ts:1-7.

---

## 10. Selection and keys

| Input | Result | Source |
|---|---|---|
| Click | opens the thread, clears the selection | SB:1694-1706, 1878 |
| Cmd+click | toggles the row. The first one also selects the open row | SB:1856-1860; threadSelectionStore.ts:36-53 |
| Shift+click | selects the range from the anchor (the open row if none) | SB:1861-1865; threadSelectionStore.ts:55-83 |
| Escape | clears the selection | apps/web/src/shortcuts/chatRouteCommands.ts:252-257 |
| Double-click or F2 | renames in place: 1px inset ring, radius 4, card fill, all text selected. Enter saves, Escape cancels, blur saves | ROW:1191-1220, 957-1000 |
| Right click | native menu, for all selected rows if the row is part of the selection | SB:3380-3388, 3412 |
| Up / Down / Home / End | move focus only, do not open | lib/sidebarTree.ts:112-124 |
| Right / Left | open or close a folder, or go to its first child / parent | lib/sidebarTree.ts:125-138 |
| Enter / Space | opens the focused row | ROW:1202-1204 |

| Shortcut | Action | KEYS line |
|---|---|---|
| Cmd+B | toggle sidebar | 64 |
| Cmd+[ / Cmd+] | back / forward | 70-71 |
| Cmd+N, Cmd+Shift+O | new thread | 136-137 |
| Cmd+Shift+[ / ] and Ctrl+Shift+Tab / Ctrl+Tab | previous / next row | 162-167 |
| Cmd+1 to Cmd+9 | open row 1-9, top to bottom | 172-176 |
| Cmd+Shift+S | settle | 169 |
| Cmd+Shift+P | pin or unpin | 170 |
| Cmd+Z | undo the last settle, snooze, unpin, archive | 171 |
| F6 / Shift+F6 | move focus between sidebar and content | 65-66 |

Collapsed folder rows are skipped by next/previous and by numbers, except the open one. GRP:239-242; SB:659-672.

---

## 11. Empty states

| Case | Text | Source |
|---|---|---|
| No projects | "No projects yet" + "Add project" button | SB:3946-3959 |
| No threads | "No threads yet" | SB:3993 |
| No search hits | "No threads found" | SB:3939 |

Centered, 12px, padding 24 8, gap 8. Text is muted at 60% (search: muted at 100%). Button: 1px border, radius 6, padding 4 10, 11/500, icon 12, row hover fill on hover. SB:3933, 3945-3957.

---

## 12. Browser mapping (PROPOSAL)

| T3 | Browser | Carries over | Changes |
|---|---|---|---|
| Project folder | Space or tab folder | folder header (7e): 32 tall, chevron, closed count, status dot, hover plus | plus = new tab in folder. Icon = space icon or emoji |
| Thread | Tab | row fills, title weights, right slot, slide and fade motion | one line, 36 tall |
| Pinned thread | Pinned tab | first in the list, pin 12 icon, no heading at rest | same |
| Open thread | Current tab | open row fill, light hairline | same |
| Unread "Done" | Background tab finished loading, not seen | title 500 | no label needed |
| Read, idle | Seen background tab | title 400 at 75% | same |
| Working | Loading tab | right slot, info color | spinner in the icon slot is the browser norm |
| Settle | Close tab | hover action in the right slot | `x` 14, full 24 tall hit area |
| Settled shelf | Recently closed | bottom shelf, closed by default, count | "Un-settle" becomes "Reopen" |
| Snoozed shelf | leave out at first | | |
| Undo in footer | "Closed tab, Undo" | text and place | Cmd+Shift+T too |
| Group heading | Tab group | heading, connector line, tint | same |
| Search field | filter tabs, or the address field | 32 tall field | product decision |
| New thread button | New tab | 28 x 28 button | `plus` icon |
| Back / forward | page back / forward | same buttons and place | the active tab's history |

| Row part | Tab version |
|---|---|
| Project icon, 16 | favicon, 16, corner radius 4 (T3 uses 25%, ProjectFavicon.tsx:108). Fallback: globe, icon-muted |
| Status icon, 14 | loading spinner, same place or in the favicon slot |
| Pin, 12 | same |
| Time | drop it. Keep the slot for the close button and number hint |
| Settle | close button, on hover, and always on the current tab if you want it easier to find |
| nothing in T3 | audio: `volume-2` / `volume-x`, 14, muted color, full color on hover. Place it left of the right slot, visible at rest, click to mute |

**Why 36px rows and not the 78px card:** the card's extra lines hold project, machine and PR data a tab does not have. The one-line row is T3's own style for a dense list. At 780px tall the list area is 636 (780 - 100 - 44), which fits 17 one-line rows or 7 cards. **COMPUTED**

```
Tab at top level (sidebar 256, row 239 x 36, radius 6)
x in row: 0   10    26  36                            191 205  215  229 239
          |   [fav16]   Page title, truncated.....     [vol14]  [ x14 ]  |
          |10 |     |10 |  14/20                       |  10 gap |     10|
y: row 36, content centered, 1px between rows (pitch 37)

Tab inside a folder: same row, title area starts at 36
x in row: 0          36                               191 205  215  229 239
          |           [fav16] 10 Page title.......     [vol14]  [ x14 ]  |
          folder name also starts at x 36

Whole column
y 0    +----------------------------------------------+
       | (o)(o)(o)   [toggle]        [<-] [->]        |  52  drag region
y 52   |  8                                           |
y 60   | [ search                      ] [filt][ + ]  |  32
y 92   |  8                                           |
y 100  | pinned tab                              [pin]|  36  + 1
       | pinned tab                              [pin]|  36  + 1
       |  8                                           |
       | [icon] Folder                            [v] |  32  + 1
       |        [fav] tab                             |  36  + 1
       |        [fav] tab  (current: filled)     [x]  |  36  + 1
       |                (free space)                  |
       | Recently closed                        4 [>] |  32
H-44   +----------------------------------------------+
       |  4 / [32x32] [32x32] ...                / 8  |  44  drag region
H      +----------------------------------------------+
```

T3 puts no icon on threads inside folders because the folder already shows it. Tabs need their favicon, so a nested tab's title starts at x 62. **PROPOSAL:** if that is too deep at 208 wide, start nested favicons at x 26.

---

## 13. UNSURE

1. The "T3 Code" mark width (53.9) and so the 257 minimum: measured with AppKit, not in Chromium. Within about 1px.
2. dnd-kit's easing for rows making room. The 200ms is from a T3 comment (CSS:2803-2804).
3. Traffic light size and spacing are from this Mac on macOS 26.7.1. Other versions may differ. Position 16,19 is from source.
4. Nothing was run. Every value is read from source, so check the look against the real app once.
5. Custom themes replace all colors in section 3 (CSS:1531-1595, 1760-1794). Not covered here.
