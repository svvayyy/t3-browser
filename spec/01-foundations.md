# 01 Foundations: color, type, spacing, radius, elevation, motion

Source: t3code clone at `694b469`. `:123` with no file means `apps/web/src/index.css:123`. `ui/x.tsx` means `apps/web/src/components/ui/x.tsx`. `tw:N` means `theme.css:N` in tailwindcss 4.3.3, the version pinned in `pnpm-workspace.yaml:98` (the clone has no node_modules, so I read the same version from another project on this Mac).

All values are for the macOS desktop app at default settings, window wider than 640px (so every `sm:` class applies), 1rem = 16px. Machine-readable copy: `tokens.json`.

**How the colors were checked.** The converter was checked on five known colors, then 305 resolved tokens were compared with Chrome 159's own output for the same CSS. 303 matched within rounding; `read-aloud-word` and `diff-modified-icon` in dark differ by up to 3 levels in blue, because their base color sits just outside sRGB.

## 1. Read this first

1. The default look is the **stock theme with no theme id**, and it follows the system light/dark setting (`hooks/useTheme.ts:43-50`). Colors come from `:1308-1484`.
2. Dark canvas and dark sidebar are both **`#000000`**. Cards, menus and popovers are `#111111`. Light canvas is `#fcfcfc`, sidebar `#fafafa`, cards `#ffffff`.
3. **Do not copy `T3_CODE_DARK_THEME_COLORS`** (`packages/shared/src/themePalettes.ts:182`). Its `#0a0a0a` canvas and flattened borders are for mobile and HTML renders, not the desktop window.
4. The left sidebar has its **own palette** (section 2.2). The same token name can differ: dark `foreground` is `#f5f5f5` in content and `#f1f3f7` in the sidebar.
5. Most dark borders and hovers are **white with alpha**, not gray. Keep the alpha so they work on both `#000000` and `#111111`.
6. No window vibrancy. The window is opaque (`apps/desktop/src/window/DesktopWindow.ts:190,613`). Blur exists only on floating surfaces.
7. A faint noise texture covers the body, sidebar and content (section 7).

## 2. Color tokens

`mix(A p%, B)` is CSS `color-mix(in srgb, …)`. `alpha(X / p%)` is X at that opacity. "@ 8%" is the token's own opacity.

### 2.1 Content and floating surfaces (`:root`)

| token | light | light source | dark | dark source | used for |
|---|---|---|---|---|---|
| background | `#fcfcfc` | zinc-25 :1311 | `#000000` | #000 :1392 | main content, page canvas, settings pages |
| app-chrome-background | `#fcfcfc` | background :1312 | `#000000` | background :1312 | html/body behind everything |
| toolbar-background | `#fcfcfc` | app-chrome-background :1313 | `#000000` | app-chrome-background :1313 | header, only when a theme id is set |
| toolbar-border | `#e4e4e7` | border :1315 | `#ffffff` @ 8% | border :1315 | header controls, only with a theme |
| toolbar-control | `#ffffff` | popover :1316 | `#111111` | popover :1316 | header buttons, only with a theme |
| toolbar-control-hover | `#f4f4f5` | accent :1318 | `#ffffff` @ 4% | accent :1318 | header buttons hover, only with a theme |
| surface-raised | `#ffffff` @ 20% | mix(card 20%, transparent) :1319 | `#111111` | mix(neutral-950 97%, white) :1393 | composer (dark), raised panels |
| foreground | `#18181b` | zinc-900 :1320 | `#f5f5f5` | neutral-100 :1394 | primary text |
| card | `#ffffff` | white :1321 | `#111111` | mix(neutral-950 97%, white) :1395 | cards, settings groups, composer (light) |
| popover | `#ffffff` | white :1323 | `#111111` | mix(neutral-950 97%, white) :1397 | menus, popovers, tooltips, dialogs fallback, outline button (light) |
| primary | `#1b4ed8` | oklch(0.488 0.217 264) :1325 | `#346bf1` | oklch(0.571 0.21 264) :1399 | default button, switch on, slider, progress bar, focus |
| primary-foreground | `#ffffff` | white :1326 | `#ffffff` | white :1326 | text on primary |
| secondary | `#fafafa` | zinc-50 :1327 | `#ffffff` @ 3% | alpha(white / 3%) :1400 | secondary button, subtle fills |
| secondary-foreground | `#27272a` | zinc-800 :1328 | `#f5f5f5` | neutral-100 :1401 | text on secondary |
| muted | `#fafafa` | zinc-50 :1329 | `#ffffff` @ 3% | alpha(white / 3%) :1402 | code blocks, muted fills, dialog footer |
| muted-foreground | `#71717b` | zinc-500 :1330 | `#a1a1a1` | neutral-400 :1403 | secondary text, inactive tabs, icons |
| placeholder | `#71717b` | muted-foreground :1331 | `#a1a1a1` | muted-foreground :1331 | input placeholder |
| secondary-label | `#71717b` | muted-foreground :1332 | `#a1a1a1` | muted-foreground :1332 | row metadata, menu shortcuts |
| icon-muted | `#71717b` | muted-foreground :1333 | `#a1a1a1` | muted-foreground :1333 | search and select icons |
| message-surface | `#ebebed` | mix(zinc-200 55%, zinc-100) :1335 | `#1e1e1e` | mix(neutral-950 92%, white) :1407 | user message bubble |
| message-action | `#1b4ed8` | primary :1337 | `#346bf1` | primary :1337 | send button |
| message-action-hover | `#3160db` | mix(primary 90%, background) :1339 | `#2f60d9` | mix(primary 90%, background) :1339 | send button hover |
| accent | `#f4f4f5` | zinc-100 :1340 | `#ffffff` @ 4% | alpha(white / 4%) :1404 | hover and active fill: ghost button, menu row, tab |
| accent-foreground | `#18181b` | zinc-900 :1341 | `#f5f5f5` | neutral-100 :1405 | text on accent |
| error | `#fb2c36` | red-500 :1342 | `#fb414a` | mix(red-500 90%, white) :1408 | error fill |
| error-foreground | `#c10007` | red-700 :1343 | `#ff6467` | red-400 :1409 | error text |
| error-surface | `#fb2c36` @ 8% | mix(error 8%, transparent) :1345 | `#fb414a` @ 16% | mix(error 16%, transparent) :1411 | error banner fill |
| destructive | `#fb2c36` | error :1346 | `#fb414a` | error :1346 | destructive button, recording dot |
| border | `#e4e4e7` | zinc-200 :1347 | `#ffffff` @ 8% | alpha(white / 8%) :1412 | default border and separators (1px) |
| input | `#d4d4d8` | zinc-300 :1348 | `#ffffff` @ 11% | alpha(white / 11%) :1413 | control outline; switch off track |
| ring | `#1b4ed8` | primary :1349 | `#346bf1` | primary :1349 | focus ring |
| info | `#2b7fff` | blue-500 :1351 | `#2b7fff` | blue-500 :1351 | info |
| info-foreground | `#1447e6` | blue-700 :1352 | `#51a2ff` | blue-400 :1414 | links in prose, info text |
| success | `#00bc7d` | emerald-500 :1362 | `#00bc7d` | emerald-500 :1362 | success |
| success-foreground | `#007a55` | emerald-700 :1363 | `#00d492` | emerald-400 :1422 | success text |
| warning | `#fe9a00` | amber-500 :1364 | `#fe9a00` | amber-500 :1364 | warning |
| warning-foreground | `#bb4d00` | amber-700 :1365 | `#ffb900` | amber-400 :1423 | warning text |
| warning-surface | `#fe9a00` @ 8% | mix(warning 8%, transparent) :1366 | `#fe9a00` @ 16% | mix(warning 16%, transparent) :1424 | warning banner fill |
| update-foreground | `#1b4ed8` | primary :1368 | `#51a2ff` | blue-400 :1425 | update text |
| code-background | `#ffffff` | mix(card 90%, background) :1380 | `#101010` | mix(card 90%, background) :1380 | code, diff and file view |
| terminal-background | `#fcfcfc` | background :1382 | `#000000` | background :1382 | terminal |
| terminal-foreground | `#18181b` | foreground :1383 | `#f5f5f5` | foreground :1383 | terminal text |
| terminal-cursor | `#26384e` | rgb(38 56 78) :1384 | `#b4cbff` | rgb(180 203 255) :1432 | terminal cursor |
| terminal-selection-background | `#253f63` @ 20% | rgb(37 63 99 / 20%) :1385 | `#b4cbff` @ 25% | rgb(180 203 255 / 25%) :1433 | terminal selection |
| app-scrollbar-thumb | `#d9d9d9` | rgb(217 217 217) :129 | `#ffffff` @ 36% | rgb(255 255 255 / 36%) :187 | scrollbar thumb |
| app-scrollbar-thumb-hover | `#bfbfbf` | rgb(191 191 191) :130 | `#ffffff` @ 45% | rgb(255 255 255 / 45%) :188 | scrollbar thumb hover |
| tool-error-icon | `#fb2c36` | error :1344 | `#fca5a5` | #fca5a5 :1410 | failed tool icon |
| diff-addition | `#00bc7d` | success :2647 | `#00bc7d` | success :2647 | added |
| diff-deletion | `#fb2c36` | destructive :2648 | `#fb414a` | destructive :2648 | deleted |
| diff-modified-icon | `#425cb1` | mix(info-foreground 50%, muted-foreground) :1489 | `#51a2ff` @ 65% | mix(info-foreground 65%, transparent) :1493 | modified file icon |
| guest | `#e12afb` | fuchsia-500 :1359 | `#e12afb` | fuchsia-500 :1359 | guest status |
| read-aloud-block | `#2b7fff` @ 9% | mix(info 9%, transparent) :1354 | `#2b7fff` @ 22% | mix(info 22%, transparent) :1415 | read-aloud block |
| read-aloud-word | `#2b7fff` @ 32% | mix(info 32%, transparent) :1355 | `#2b7fff` @ 55% | mix(info 55%, transparent) :1416 | read-aloud word |

`card-foreground`, `popover-foreground`, `message-foreground`, `toolbar-foreground`, `toolbar-control-foreground`, `code-foreground` all equal `foreground`. `destructive-foreground` equals `error-foreground`. `update` equals `primary`. In-page rules read the `--contrast-*` copy of a token (`:300-334`, `:1797-1944`); at contrast 100 it is identical.

`diff-modified-icon` light is `#425cb1` because blue-700 and zinc-500 are mixed 50/50.

### 2.2 Left sidebar (`[data-app-sidebar]`, `:1440-1484`, set at `components/AppSidebarLayout.tsx:492`)

| token | light | light source | dark | dark source | used for |
|---|---|---|---|---|---|
| background | `#fcfcfc` | zinc-25 :1441 | `#000000` | #000 :1462 | fields inside the sidebar |
| foreground | `#18181b` | zinc-900 :1442 | `#f1f3f7` | #f1f3f7 :1463 | titles set with text-foreground |
| card | `#ffffff` | white :1443 | `#000000` | #000 :1464 |  |
| accent | `#f4f4f5` | zinc-100 :1445 | `#191a1d` | #191a1d :1466 |  |
| accent-foreground | `#18181b` | zinc-900 :1446 | `#f7f9ff` | #f7f9ff :1467 |  |
| muted | `#fafafa` | zinc-50 :1447 | `#0a0a0a` | #0a0a0a :1468 |  |
| muted-foreground | `#71717b` | zinc-500 :1448 | `#a3a3a3` | #a3a3a3 :1469 |  |
| secondary-label | `#71717b` | inherited from :root :1332 | `#8f8f8f` | #8f8f8f :1482 | row metadata |
| border | `#e4e4e7` | zinc-200 :1449 | `#ffffff` @ 8% | rgb(255 255 255 / 8%) :1470 | right edge line |
| input | `#d4d4d8` | zinc-300 :1450 | `#ffffff` @ 18% | rgb(255 255 255 / 18%) :1471 |  |
| sidebar | `#fafafa` | zinc-50 :1451 | `#000000` | card :1472 | sidebar fill |
| sidebar-foreground | `#18181b` | zinc-900 :1452 | `#f1f3f7` | foreground :1473 | row titles |
| sidebar-muted-foreground | `#71717b` | zinc-500 :1453 | `#a3a3a3` | muted-foreground :1474 | inactive row text, section headers |
| sidebar-control-surface | `#f4f4f5` | zinc-100 :1454 | `#0a0a0a` | muted :1475 | outline controls |
| sidebar-row-hover | `#fcfcfc` | zinc-25 :1455 | `#f1f3f7` @ 8% | mix(contrast-foreground 8%, transparent) :1476 | row hover |
| sidebar-row-active | `#ffffff` | white :1456 | `#f1f3f7` @ 11% | mix(contrast-foreground 11%, transparent) :1477 | open row, pressed row |
| sidebar-row-selected | `#ffffff` | white :1457 | `#f1f3f7` @ 7% | mix(contrast-foreground 7%, transparent) :1478 | multi-selected row, active nav button |
| sidebar-border | `#e4e4e7` | zinc-200 :1458 | `#ffffff` @ 8% | border :1479 | dividers, active row outline (light) |
| sidebar-icon-color | `#86858e` | inherited from :root :138 | `#8b8b8b` | inherited from :root :138 | nav icons at rest |
| placeholder | `#71717b` | inherited from :root :1331 | `#a1a1a1` | inherited from :root :1331 |  |
| icon-muted | `#71717b` | inherited from :root :1333 | `#a1a1a1` | inherited from :root :1333 |  |

`placeholder`, `icon-muted` and `sidebar-icon-color` are not redefined here, so they keep the value computed at `:root`. That is why dark nav icons are `#8b8b8b`: 85% `#a1a1a1` over the root sidebar color `#111111`, not over black (`:138-142`).

Dark row fills on `#000000` come out as: hover `#131314`, active `#1b1b1b`, selected `#111111`.

### 2.3 Which surface gets which color

| surface | light | dark | cite |
|---|---|---|---|
| native window before first paint | `#ffffff` | `#000000` | DesktopWindow.ts:190-192 |
| html / body | `#fcfcfc` + grain | `#000000` + grain | :913-916, :2032 |
| left sidebar | `#fafafa` + grain | `#000000` + grain | ui/sidebar.tsx:434 |
| sidebar right edge | 1px `#e4e4e7` | 1px white 8% (`#141414`) | ui/sidebar.tsx:427 |
| content area | `#fcfcfc` + grain | `#000000` + grain | ui/sidebar.tsx:782 |
| card | `#ffffff` | `#111111` | :1321, :1395 |
| menu / select / popover | white at 83.6% + blur | `#111111` at 83.6% + blur | :620-642 |
| tooltip (default) | `#ffffff`, solid | `#111111`, solid | ui/tooltip.tsx:189 |
| dialog | `#fcfcfc` at 80% + blur | `#000000` at 80% + blur | :584-608 |
| dialog scrim | `#fcfcfc` at 60%, blur 4px | `#000000` at 64%, blur 4px | :610-618 |
| sheet scrim | `#fcfcfc` at 60%, blur 4px | `#000000` at 60%, blur 4px | ui/sheet.tsx:26 |
| separator | 1px `#e4e4e7` | 1px white 8% | ui/separator.tsx:9 |

The 83.6% is `mix(S 18%, S at 80%)`: 0.18 + 0.82 × 0.80.

### 2.4 Text selection, find, scrollbars

| item | light | dark | cite |
|---|---|---|---|
| text selection | no `::selection` rule: engine default | same | searched index.css and all .tsx |
| find match | text `#21180a` on `#ffde8b` | text `#f5f5f5` on `#8c6c1f` | :516-527 |
| find match, current | text `#21180a` on `#eea52b` | same | :529-538 |
| scrollbar thumb | `#d9d9d9` | white 36% (`#5c5c5c` on black) | :129, :187 |
| scrollbar thumb hover | `#bfbfbf` | white 45% (`#737373` on black) | :130, :188 |
| native scrollbar | 6px wide, transparent track, thumb radius 3px | same | :124, :2124-2139 |
| ScrollArea bar | 6px, fully round; 1px from the edge, 4px inset at both ends | same | ui/scroll-area.tsx:109,117 |

ScrollArea bars are invisible at rest. They fade in over 100ms on hover or scroll, and fade out over 150ms after a 300ms delay (`ui/scroll-area.tsx:109`).

### 2.5 Tailwind colors behind the tokens

| name | oklch | hex | tw line |
|---|---|---|---|
| zinc-25 (local, :262) | oklch(99.2% 0 0) | `#fcfcfc` | – |
| zinc-50 | oklch(98.5% 0 none) | `#fafafa` | 238 |
| zinc-100 | oklch(96.7% 0.001 286.375) | `#f4f4f5` | 239 |
| zinc-200 | oklch(92% 0.004 286.32) | `#e4e4e7` | 240 |
| zinc-300 | oklch(87.1% 0.006 286.286) | `#d4d4d8` | 241 |
| zinc-500 | oklch(55.2% 0.016 285.938) | `#71717b` | 243 |
| zinc-800 | oklch(27.4% 0.006 286.033) | `#27272a` | 246 |
| zinc-900 | oklch(21% 0.006 285.885) | `#18181b` | 247 |
| neutral-100 | oklch(97% 0 none) | `#f5f5f5` | 251 |
| neutral-400 | oklch(70.8% 0 none) | `#a1a1a1` | 254 |
| neutral-950 | oklch(14.5% 0 none) | `#0a0a0a` | 260 |
| red-400 | oklch(70.4% 0.191 22.216) | `#ff6467` | 14 |
| red-500 | oklch(63.7% 0.237 25.331) | `#fb2c36` | 15 |
| red-700 | oklch(50.5% 0.213 27.518) | `#c10007` | 17 |
| blue-400 | oklch(70.7% 0.165 254.624) | `#51a2ff` | 134 |
| blue-500 | oklch(62.3% 0.214 259.815) | `#2b7fff` | 135 |
| blue-700 | oklch(48.8% 0.243 264.376) | `#1447e6` | 137 |
| emerald-400 | oklch(76.5% 0.177 163.223) | `#00d492` | 86 |
| emerald-500 | oklch(69.6% 0.17 162.48) | `#00bc7d` | 87 |
| emerald-700 | oklch(50.8% 0.118 165.612) | `#007a55` | 89 |
| amber-400 | oklch(82.8% 0.189 84.429) | `#ffb900` | 38 |
| amber-500 | oklch(76.9% 0.188 70.08) | `#fe9a00` | 39 |
| amber-700 | oklch(55.5% 0.163 48.998) | `#bb4d00` | 41 |
| fuchsia-300 | oklch(83.3% 0.145 321.434) | `#f4a8ff` | 181 |
| fuchsia-500 | oklch(66.7% 0.295 322.15) | `#e12afb` | 183 |
| fuchsia-600 | oklch(59.1% 0.293 322.896) | `#c800de` | 184 |

`primary` is not a Tailwind color: light `oklch(0.488 0.217 264)` = `#1b4ed8` (:1325), dark `oklch(0.571 0.21 264)` = `#346bf1` (:1399).

## 3. States of shared controls

Hex in brackets is the result on the canvas (`#fcfcfc` / `#000000`). Hover also applies while a button's menu is open (`data-pressed`).

| control | rest | hover | pressed / active | focus | disabled | cite |
|---|---|---|---|---|---|---|
| ghost button | transparent, text `foreground`, icon `muted-foreground` | bg `accent` (`#f4f4f5` / `#0a0a0a`) | same bg, scale 0.97 | ring, section 9 | opacity 64% | ui/button.tsx:12,61 |
| ghost-muted button | text `muted-foreground` | bg `accent`, text `foreground` | scale 0.97 | ring | 64% | ui/button.tsx:63 |
| outline button, light | bg `#ffffff`, border `#d4d4d8`, shadow xs/5 | bg `accent` at 50% | no shadow, scale 0.97 | ring | 64% | ui/button.tsx:76 |
| outline button, dark | bg white 3.52% (`#090909`), border white 11% (`#1c1c1c`) | bg white 7.04% (`#121212`) | no shadow, scale 0.97 | ring | 64% | ui/button.tsx:76 |
| primary button | bg and border `primary`, white text, inner top line white 16%, shadow xs in primary 24% | bg `primary` at 90% (`#3160db` / `#2f60d9`) | inner top line black 8%, no shadow | ring white, 1px gap in `ring` | 64% | ui/button.tsx:55 |
| destructive button | bg `destructive`, white text | bg at 90% | as primary | ring | 64% | ui/button.tsx:57 |
| secondary button | bg `secondary` | `secondary` × 90% | `secondary` × 80% | ring | 64% | ui/button.tsx:79 |
| toggle | transparent | bg `accent` | on: bg `input` at 64% | ring | 64% | ui/toggle.tsx:7 |
| input, light | bg `#fcfcfc`, border `#d4d4d8`, shadow xs/5 | no change | – | border `ring` + 3px inner ring at 24% | 64% | ui/input.tsx:66 |
| input, dark | bg white 3.52%, border white 11% | no change | – | same, ring `#346bf1` | 64% | ui/input.tsx:66 |
| ghost input group | transparent | bg `muted` at 40% | – | bg `background` + input focus | 64% | ui/input-group.tsx:25 |
| menu row | text `foreground`, icon `muted-foreground` at 80% | bg `accent`, text `accent-foreground` | checked: bg `foreground` 8% | same as hover | 64% | ui/menu.tsx:156,275 |
| command palette row | transparent | bg `foreground` 9% | selected: `foreground` 6% | – | – | ui/command.tsx:281, :1837-1846 |
| sidebar thread row | see 2.2 | `sidebar-row-hover` | open: `sidebar-row-active`; multi-selected: `sidebar-row-selected`; light adds a 1px inner line, `sidebar-border` at 70% | ring | – | sidebar/SidebarThreadRow.tsx:1314-1324 |
| sidebar nav button | icon `sidebar-icon-color` | `sidebar-row-hover`, icon `sidebar-foreground` | press `row-active`; current `row-selected` + weight 500 | 2px inner ring | 64% | ui/sidebar.tsx:889 |
| panel tab | text `muted-foreground` | bg `accent` at 60%, text `foreground` | open: bg `accent`, text `foreground` | – | – | RightPanelTabs.tsx:1273-1277 |

The 0.97 press scale is skipped on buttons that open a popup (`ui/button.tsx:12`).

## 4. Themes and contrast

### 4.1 Built-in themes

Stock is the default. Five others ship: T3 Chat, Grove, Ocean, Ember, Iris (`packages/shared/src/themePalettes.ts:1`). Each has light and dark palettes of the same 61 roles. Picking one sets `data-theme-id`, writes the roles as `--app-theme-*` variables (`apps/web/src/themePalette.ts:840-868`), and `:1531-1595` remaps every token to them. All roles are in `tokens.json` under `themes`.

What changes besides color when a theme is set:
- Header gets its own background, and header buttons become filled with a border (`:1673-1719`). In stock they stay ghost.
- `primary` becomes the theme's `messageAction`, not its `accent` (`:1550`).
- Sidebar right edge becomes sidebar text color at 10% light / 8% dark (`:1781-1785`). T3 Chat dark uses its own border color (`:1790`).
- T3 Chat uses a 128px grain tile at 2.745% (`:2027-2030`).
- Success and info colors never change (`:1527-1528`).

Main roles, sRGB hex (converted from oklch):

**light**

| role → token | t3-chat | grove | ocean | ember | iris |
|---|---|---|---|---|---|
| canvas → background | `#fdf7fd` | `#f3f7f4` | `#f5f7f8` | `#f9f7f5` | `#f8f7f9` |
| surface → card | `#faf3fb` | `#f3f7f4` | `#f5f7f8` | `#f9f7f5` | `#f8f7f9` |
| surfaceOverlay → popover | `#ffffff` | `#e7e9e8` | `#e8e9eb` | `#ece9e9` | `#ebe9ed` |
| text → foreground | `#501854` | `#241523` | `#241523` | `#241523` | `#241523` |
| mutedForeground → muted-foreground | `#8d1255` | `#6e696f` | `#6f6873` | `#74686f` | `#726874` |
| border → border | `#eee1ed` | `#cbd5d1` | `#cdd4dc` | `#ddd2ce` | `#d6d1de` |
| input → input | `#e7c1dc` | `#becbc5` | `#c0c9d4` | `#d4c6c1` | `#ccc5d6` |
| focus → ring | `#db2777` | `#1b7d50` | `#2672af` | `#ae552a` | `#7253b9` |
| accentSurface → accent | `#f3e6f5` | `#d5e6dd` | `#d8e4ee` | `#eee0d9` | `#e5e0f0` |
| messageAction → primary | `#db2777` | `#8f6410` | `#0a6f75` | `#b23535` | `#a82c87` |
| sidebar → sidebar | `#f2e1f4` | `#e2ede7` | `#e4ecf2` | `#f3eae5` | `#edeaf4` |
| sidebarRowHover → sidebar-row-hover | `#f8f8f7` | `#cae0d5` | `#cdddea` | `#ead8cf` | `#ded8ed` |
| sidebarRowActive → sidebar-row-active | `#f8f8f7` | `#bad7c9` | `#bed4e5` | `#e5ccc0` | `#d4cce8` |
| sidebarBorder → sidebar-border | `#eceae9` | `#cbd3d0` | `#cdd2d9` | `#dad0ce` | `#d5d0db` |
| toolbarControl → toolbar-control | `#f3e6f5` | `#e2ede7` | `#e4ecf2` | `#f3eae5` | `#edeaf4` |

**dark**

| role → token | t3-chat | grove | ocean | ember | iris |
|---|---|---|---|---|---|
| canvas → background | `#1f1a24` | `#1b2821` | `#17212b` | `#291e1a` | `#1d1929` |
| surface → card | `#29232d` | `#1b2821` | `#17212b` | `#291e1a` | `#1d1929` |
| surfaceOverlay → popover | `#100a0e` | `#444d49` | `#414851` | `#4f4543` | `#454250` |
| text → foreground | `#f9f8fb` | `#fffaff` | `#fffaff` | `#fffaff` | `#fffaff` |
| mutedForeground → muted-foreground | `#e7d0dd` | `#9da5a2` | `#969ca6` | `#a59996` | `#9690a1` |
| border → border | `#27242c` | `#415f4f` | `#405567` | `#664c3f` | `#4d4366` |
| input → input | `#302029` | `#4f725f` | `#4f677b` | `#7a5d4d` | `#5d527b` |
| focus → ring | `#db2777` | `#69d69a` | `#70b9ee` | `#f09a64` | `#9d7df2` |
| accentSurface → accent | `#463753` | `#325c46` | `#324e66` | `#644330` | `#433765` |
| messageAction → primary | `#a3004c` | `#e3b34e` | `#5bd0d6` | `#f78a7a` | `#f099d8` |
| sidebar → sidebar | `#171018` | `#21362b` | `#1e2d3b` | `#39281f` | `#272139` |
| sidebarRowHover → sidebar-row-hover | `#261922` | `#2a4938` | `#283e50` | `#4f3528` | `#352c4f` |
| sidebarRowActive → sidebar-row-active | `#261922` | `#2f5641` | `#2f495f` | `#5d3f2d` | `#3f345e` |
| sidebarBorder → sidebar-border | `#322028` | `#6f7a75` | `#6d757f` | `#7e716e` | `#736d7e` |
| toolbarControl → toolbar-control | `#362d3d` | `#2a4b39` | `#293f52` | `#513728` | `#362d51` |

### 4.2 Contrast setting

Range 50 to 200, default 100 (`packages/contracts/src/settings.ts:171-177`). `appearanceContrast.ts:3-10` sets:

- base = min(c, 100)%
- boost = max(c − 100, 0)%
- border boost = boost / 4

Rules (`:1797-1944`), where target is black in light and white in dark (`:128`, `:185`):

| kind | formula |
|---|---|
| text tokens | mix in **oklab**: token at base% with its background, then boost% of target |
| ring | same as text, but uses border boost |
| border, input, accent, row fills | mix in **srgb**: alpha × base%, then border boost% of `foreground` |

`primary`, `background`, `card`, `popover`, `muted`, `secondary` and status colors do not react.

| token | 50 | 75 | 100 | 150 | 200 |
|---|---|---|---|---|---|
| foreground, light | `#808082` | `#49494b` | `#18181b` | `#040405` | `#000000` |
| foreground, dark | `#5f5f5f` | `#a7a7a7` | `#f5f5f5` | `#fafafa` | `#ffffff` |
| muted-foreground, light | `#b4b4ba` | `#92929a` | `#71717b` | `#27272c` | `#000000` |
| muted-foreground, dark | `#3b3b3b` | `#6c6c6c` | `#a1a1a1` | `#cfcfcf` | `#ffffff` |
| border, light | `#e4e4e7` @ 50% | @ 75% | `#e4e4e7` | `#cbcbce` | `#b1b1b4` |
| border, dark | white @ 4% | @ 6% | @ 8% | `#f9f9f9` @ 19.5% | `#f7f7f7` @ 31% |
| input, dark | white @ 5.5% | @ 8.3% | @ 11% | `#f9f9f9` @ 22.1% | `#f7f7f7` @ 33.3% |
| accent, dark | white @ 2% | @ 3% | @ 4% | `#f7f7f7` @ 16% | `#f6f6f6` @ 28% |
| ring, light | `#88aaf0` | `#517fe5` | `#1b4ed8` | `#1440b4` | `#0e3292` |
| ring, dark | `#0e255d` | `#2046a4` | `#346bf1` | `#4d80f5` | `#6593f8` |

### 4.3 Glass opacity setting

40 to 100, default 80 (`settings.ts:160-169`). At 100 the blur and saturation are switched off (`appInit.tsx:110-119`).

## 5. Fonts

| role | CSS stack | what macOS shows | native equivalent |
|---|---|---|---|
| UI | `-apple-system, BlinkMacSystemFont, "Inter Variable", "Segoe UI", system-ui, sans-serif` (:211-212) | **SF Pro**, the system font | `NSFont.systemFont(ofSize:weight:)` |
| mono | `ui-monospace, "SF Mono", "SFMono-Regular", Menlo, Consolas, "Liberation Mono", monospace` (:213-214) | **Menlo** on this Mac, not SF Mono | `NSFont(name: "Menlo-Regular", size:)` |
| composer | the UI font unless set separately (`appearanceFonts.ts:80`) | SF Pro | same as UI |
| terminal icons | `SymbolsNerdFontMono-Regular.woff2` (`packages/terminal-ghostty/src/surface.ts:30`) | bundled | only for a terminal |

Measured on this Mac by comparing text widths in Chrome 159 with AppKit, using the same string:

| size | Chrome BlinkMacSystemFont | NSFont.systemFont | Chrome Menlo | NSFont Menlo |
|---|---|---|---|---|
| 12 | 118.078 | 118.072 | 144.500 | 144.492 |
| 13 | 126.391 | 126.388 | 156.547 | 156.533 |
| 14 | 134.750 | 134.743 | 168.578 | 168.574 |

- System font widths match, so AppKit's built-in tracking is already right. **Add no letter spacing** to UI text.
- In Chrome, `-apple-system`, `ui-monospace`, `"SF Mono"` and `SFMono-Regular` all fell through to the fallback here. UI text gets SF Pro from the second name, `BlinkMacSystemFont`. Mono text lands on Menlo because SF Mono is not installed as a normal font.
- If the builder prefers SF Mono (`monospacedSystemFont`), it is about 2.7% wider than Menlo. That is a design choice, not a match.

### Font files and licenses

| font | from | license | needed on macOS? |
|---|---|---|---|
| SF Pro | part of macOS | Apple's terms; use through the system API, do not bundle | yes, via API |
| Menlo | part of macOS | ships with the OS; do not bundle | yes, via API |
| Inter Variable | npm `@fontsource-variable/inter` ^5.3.0 (`apps/web/package.json:31`), imported at `main.tsx:5` | OFL-1.1. UNSURE: from general knowledge; the package's license file is not in the clone | no, never reached |
| Symbols Nerd Font Mono | file in `packages/terminal-ghostty/src/fonts/` | MIT (`third-party-licenses.config.json:138-141`) | only for a terminal |

T3 Code's own code is MIT (`LICENSE`).

### Rendering

- Font smoothing default is on, which sets `-webkit-font-smoothing: antialiased` (`appearanceFonts.ts:110-111`, `settings.ts:570`). Text is grayscale and slightly thinner than default macOS text.
- For AppKit drawing, the likely match is `CGContext.setShouldSmoothFonts(false)`. UNSURE: not compared side by side on the 1x display.
- Text inputs use `word-spacing: 0.01px` to dodge a Chromium bug (`:1969-1971`). Ignore it natively.
- Code has no ligature override. URL fields turn ligatures off (`:1954-1957`).

## 6. Type scale

Interface size is the root size: default 16, range 12 to 20 (`settings.ts:189-195`, `appearanceFonts.ts:101`). Everything in rem scales with it. Code (13, range 10 to 18), terminal (12, range 8 to 20) and a separately set prompt size (14) are fixed px.

| class | size / line height | cite | uses in .ts/.tsx |
|---|---|---|---|
| text-5xs | 7 / 7 | :229-230 | provider badge icons |
| text-4xs | 8 / 8 | :227-228 | 2 |
| text-3xs | 10 / 14 | :225-226 | 68 |
| text-2xs | 11 / 16 | :223-224 | 189 |
| **text-xs** | **12 / 16** | tw:347-348 | 1163 |
| **text-sm** | **14 / 20** | tw:349-350 | 610 |
| text-base | 16 / 24 | tw:351-352 | 53 |
| text-lg | 18 / 28 | tw:353-354 | 7 |
| text-xl | 20 / 28 | tw:355-356 | 8 |
| text-2xl | 24 / 32 | tw:357-358 | 12 |
| text-3xl | 30 / 36 | tw:359-360 | 5 |

Weights: 400 body, **500 for almost all emphasis** (504 uses), 600 titles (127), 700 only `<strong>` and 5 other spots. Line height overrides: tight 1.25, snug 1.375, normal 1.5, relaxed 1.625 (tw:391-394). Tracking: tight −0.025em, wide 0.025em, wider 0.05em, widest 0.1em (tw:385-389). Body default is 400, line height 1.5.

| role | size / line | weight | color | extra | cite |
|---|---|---|---|---|---|
| page header title | 14 / 20 | 500 | `foreground` | parents in `muted-foreground`, 12px gaps | WorkspaceBreadcrumb.tsx:14,51-52 |
| sidebar wordmark | 14 / 20 | 500 | "Code" in `muted-foreground` | tracking −0.35px | sidebar/SidebarChrome.tsx:200-205 |
| sidebar thread title | 14 / 20 | 500; 400 when receded | `sidebar-foreground`; 75% when receded | | sidebar/SidebarThreadRow.tsx:1405-1417 |
| sidebar row metadata | 12 / 16 | 400 | `secondary-label` | tabular digits for counts | sidebar/SidebarThreadRow.tsx:1638,1729 |
| sidebar section header | 14 / 20 | 500 | `sidebar-muted-foreground` | | sidebar/SidebarThreadHeader.tsx:67 |
| sidebar nav button | 14 / 20 | 400; 500 when current | `sidebar-foreground` | 8px gap | ui/sidebar.tsx:889,898 |
| panel tab | 12 / 16 | 400 | see section 3 | | RightPanelTabs.tsx:1273 |
| button | 14 / 20 | 500 | by variant | | ui/button.tsx:12 |
| button xs, compact | 12 / 16 | 500 | by variant | | ui/button.tsx:21,47 |
| input | 14, line height = field height | 400 | `foreground` | placeholder `placeholder` | ui/input.tsx:22,66 |
| menu item | 14 / 20 | 400 | `foreground` | | ui/menu.tsx:156 |
| menu group label | 12 / 16 | 500 | `muted-foreground` | | ui/menu.tsx:314 |
| menu shortcut | 12 / 16 | 500 | `secondary-label` | tracking 1.2px | ui/menu.tsx:338 |
| key cap | 12 / 16 | 500 | `muted-foreground` | 20px tall, radius 4, bg `foreground` 7% | ui/kbd.tsx:16-19 |
| tooltip | 12 / 16 | 400 | `popover-foreground` | | ui/tooltip.tsx:186 |
| popover title | 14 / 14 | 600 | `popover-foreground` | | ui/popover.tsx:154 |
| dialog title | 20 / 27.5 | 600 | `popover-foreground` | | ui/dialog.tsx:274 |
| dialog body | 14 / 20 | 400 | `muted-foreground` | | ui/dialog.tsx:284 |
| settings section title | 16 / 24 | 600 | `foreground` | | settings/settingsLayout.tsx:261 |
| settings row title | 14 / 20 | 500 | `foreground` | | settings/settingsLayout.tsx:520 |
| settings row description | 12 / 18 | 400 | `muted-foreground` | | settings/settingsLayout.tsx:543 |
| page load error title | 24 / 30 | 600 | `foreground` | | preview/PreviewUnreachable.tsx:32 |
| prose | 14 / 22.75 | 400 | `foreground` at 90% | links `info-foreground` | ChatMarkdown.tsx:2691, :2359 |
| prose h1 / h2 / h3 / h4 | 20 / 18 / 16 / 14, line 1.3 | 600 | `foreground` | margin 20 above, 8 below | :2162-2190 |
| prose inline code | 0.85em (11.9) | 400 | on `foreground` 10%, radius 4 | padding 0.1em 0.35em | :2446-2455 |
| code block | 13 | 400 | mono | bg `muted`, 1px border, radius 8 | :2048-2052, :2466-2475 |

## 7. Grain and gradients

Grain is an SVG noise tile baked into each surface's background, under the content (`:2019-2036`): fractal noise, base frequency 0.9, 4 octaves, stitched, 256×256px, drawn at 3.5% opacity. It is on the body (`:2032`), the sidebar (`ui/sidebar.tsx:434`) and the content area (`ui/sidebar.tsx:782`). Cards, menus and dialogs have none.

Measured in Chrome 159 over a full 256px tile:

| surface | average with grain | per-channel spread (std dev) | range |
|---|---|---|---|
| `#fcfcfc` | `#fbfbfb` | 0.6 | 247–252 |
| `#fafafa` | `#f9f9f9` | 0.7 | 245–250 |
| `#000000` | `#030303` | 1.0 | 0–8 |
| `#111111` (not used by default) | `#141414` | 1.0 | 17–24 |

So dark mode is not a flat black on screen. Natively: pre-render one 256px tile and draw it as a repeating pattern at 1:1 pixels. The noise is in color, not gray.

Gradients in the chrome:
- Header scroll fade: a mask over the top 24px (`:167`), opacity 0, 10, 30, 58, 82, 96, 100% at 0, 10, 24, 42, 62, 82, 100% (`:644-681`). The 6px scrollbar lane is not faded.
- Sidebar artwork: 80px tall band at the top, **only on Nightly and Dev builds** by default (`SidebarStageBackdrop.tsx:14-25,60`). Release builds show nothing. Colors are in `tokens.json` under `stageArt`.
- Primary buttons are flat, with no gradient.

## 8. Spacing, radius, borders, elevation

**Spacing.** Unit 4px (tw:325); half steps are used. Most common gaps: 8, 6, 4, 12. Most common paddings: x 12, 16, 8; y 8, 12, 6, 4.

| token | px | cite |
|---|---|---|
| header height, macOS | 52 (the Windows/Linux overlay rule at :194 does not apply) | :156, lib/windowControlsOverlay.ts:10-11 |
| traffic lights | x 16, y 19 | DesktopWindow.ts:76-77,443-447 |
| sidebar content inset | 8 | :136 |
| sidebar icon-to-text gap | 8 | :137 |
| sidebar row inner padding | 10 | :143 |
| page gutter | 20 | :180 |
| header control size / gap | 28 / 12 | :181, :159 |
| command palette shell / content inset | 8 / 16 | :144-145 |
| floating content inset | 12 | :146 |
| chat column max width | 736 | :168 |
| thread details panel | 280 | :170 |
| menu offset from trigger | 4 | ui/menu.tsx:33 |

Control heights: 20, 24 (xs), 28 (sm, compact), **32 (default)**, 36 (lg), 40 (xl) (`ui/button.tsx:18-51`). Menu rows 28 (`ui/menu.tsx:156`). Icons default to 16px, 14px in xs and compact buttons. Lucide stroke is 1.75, not 2 (`:1961-1964`).

**Radius.** Base is 8px (`:1310`).

| name | px | cite | typical use |
|---|---|---|---|
| xs | 2 | tw:397 | tiny marks |
| sm, plain `rounded` | 4 | :335, tw:508 | menu rows, badges, key caps |
| md | 6 | :336 | compact and xs toggles, tabs, tooltips, thread rows |
| lg, control-radius | 8 | :337, :135 | buttons, inputs, menus, popovers |
| xl | 12 | :338 | settings rows, grouped cards |
| 2xl | 16 | :339 | dialogs, composer, command palette |
| 3xl | 20 | :340 | rare |
| full | pill | | switches, pills, scrollbar thumb |

An inner highlight sits on a pseudo-element with radius minus 1px. CSS corners are circular arcs, so use `.circular`, not SwiftUI's `.continuous`.

**Borders.** Always 1px. Default color `border`; controls use `input`. In light mode control backgrounds are clipped inside the border (`not-dark:bg-clip-padding`).

**Shadows** (x y blur spread, color):

| name | light | dark | cite |
|---|---|---|---|
| control (xs/5) | 0 1 2 0 black 5% | same | tw:407, ui/button.tsx:76 |
| control edge line | 1px under the top edge, black 4% | 1px above, white 6% (2% when pressed) | ui/button.tsx:76 |
| primary button | 0 1 2 0 `primary` 24% + inner top line white 16% | same | ui/button.tsx:55 |
| menu / select / popover | 0 16 40 −18 black 55% | 0 18 44 −18 black 80% | ui/menu.tsx:69, ui/popover.tsx:118 |
| dialog | 0 24 64 −24 black 65% | 0 24 72 −20 black 90% + inner top line white 4% | :592, :600-602 |
| tooltip (md/5) | 0 4 6 −1 black 5%, 0 2 4 −2 black 5% | same | ui/tooltip.tsx:189 |
| toast, glass tooltip | 0 20 25 −5 and 0 8 10 −6, black 25% | same | ui/toast.tsx:704, tw:411 |
| composer | 0 1 2 0 black 5% | none | :238, chat/ComposerSurface.tsx:41 |

CSS blur is twice the Gaussian sigma, so for `CALayer.shadowRadius` start from half the blur value. Negative spread needs an inset `shadowPath`. UNSURE: conversion is from general knowledge, not measured.

**Glass.**

| surface | fill | blur | saturation | border |
|---|---|---|---|---|
| menu, popover (`dropdown-glass`) | `popover` at 83.6% | 12 light / 16 dark | none | `foreground` at 10% (:632-637) |
| dialog (`dialog-glass`) | `background` at 80% | 12 / 16 | 1.14 / 1.08 | `foreground` 10% light, white 8% dark (:587-599) |
| pill button (`surface-glass`) | `background` at 80% | 12 / 16 | 1.14 / 1.08 | `border` at 60% |

Values: `:152-154`, `:189-190`. This is a neutral CSS blur, not a macOS material; `NSVisualEffectView` adds its own tint. With no blur available the app falls back to a solid fill (`:474`, `:605`, `:639`), and at 80%+ opacity a solid fill is close.

## 9. Focus rings

Only shown for keyboard focus (`focus-visible`). Always drawn **inside** the control, so nothing is clipped.

| kind | drawing, from the outer edge inward | color light / dark | cite |
|---|---|---|---|
| buttons, toggles, badges, scroll areas | 1px gap in `background`, then 2px ring | `#1b4ed8` / `#346bf1` | ui/button.tsx:12 |
| primary button | 1px in `ring`, then 2px white | white | ui/button.tsx:55 |
| inputs, selects | border turns `ring`, plus 3px inner ring at 24% | `#1b4ed8` / `#346bf1` | ui/input.tsx:66 |
| sidebar buttons | 2px ring at the edge, no gap | same | ui/sidebar.tsx:889 |
| checkbox | 2px outline inside | same | ui/checkbox.tsx:6 |
| workspace area (F6) | 2px outline inside | same | :2992-2998 |
| slider thumb | 1px `background`, then 2px ring | same | :1243-1247 |
| menus and popovers themselves | none | – | :905-912 |

Invalid input: border `destructive` at 36%, 64% when focused, with ring `destructive` at 16% light / 24% dark (`ui/input.tsx:66`).

## 10. Motion

| curve | cubic-bezier | cite |
|---|---|---|
| default, and `ease-in-out` | 0.4, 0, 0.2, 1 | tw:436, tw:493 |
| `ease-out` | 0, 0, 0.2, 1 | tw:435 |
| `ease-drawer` | 0.32, 0.72, 0, 1 | :235 |

| what | timing | cite |
|---|---|---|
| any transition with no duration | 150ms, default curve | tw:492 |
| **row, tab and button hover fill** | **instant**; buttons only animate shadow and scale | ui/button.tsx:12, ui/menu.tsx:156 |
| button press scale to 0.97 | 150ms, default curve | ui/button.tsx:12 |
| **sidebar and panel open/close** | **0ms by default**; setting allows 0 to 400ms, `ease-out` | settings.ts:178-187, ui/sidebar.tsx:409,421 |
| popover, tooltip in and out | 150ms, opacity 0→1, scale 0.98→1 from the trigger side | ui/popover.tsx:108, ui/tooltip.tsx:186 |
| menu, select | no open or close transition in the classes | ui/menu.tsx:69, ui/select.tsx:156 |
| tooltip open delay | 600ms for shared tooltips | ui/shared-tooltip.tsx:35 |
| dialog | 200ms ease-in-out, opacity + scale 0.98→1; scrim fades 200ms | ui/dialog-styles.ts:2,11 |
| sheet | 200ms ease-in-out, opacity + slide | ui/sheet.tsx:98 |
| sidebar list reorder | 150ms, browser `ease-out` keyword (0, 0, 0.58, 1) | Sidebar.motion.ts:1 |
| toast | move 500ms (0.22, 1, 0.36, 1), fade 500ms, height 150ms | ui/toast.tsx:704 |
| switch thumb | 150ms slide; track color 200ms | ui/switch.tsx:14,29 |
| page load bar | 2px tall, `primary`; grows 4%→90% over 5.3s (0.1, 0.5, 0.2, 1); on finish fills in 150ms, fades 150ms after 220ms | :2768-2789, preview/PreviewChromeRow.tsx:305 |
| skeleton | 2.4s loop, opacity 1 ↔ 0.55, in 4 steps | :263, :341-359 |
| status pulse | 2s loop, opacity 1 ↔ 0.5, in 6 steps | :266, :378-392 |
| spinner | 1s linear | tw:438 |

Reduce Motion: spinners, skeletons and pulses stop (`motion-safe:`), the load bar holds at 90% (`:2791-2800`), and panel animation is forced off (`panelAnimations.ts:40-42`). The switch from light to dark suppresses transitions for one frame (`hooks/useTheme.ts:326-340`).

## 11. UNSURE

1. **Menlo versus SF Mono.** Measured in headless Chrome 159, not in T3 Code itself, which ships Electron 44.13.3 (`pnpm-lock.yaml:10875`). A Mac with SF Mono installed as a font would show SF Mono.
2. **Inter's license** is from general knowledge; the license file is not in the clone. It does not matter if Inter is not bundled.
3. **Native font smoothing match** has not been compared on Will's 1x display.
4. **Shadow and blur conversion** to CALayer / Core Image is a starting point, not measured.
5. **Text selection color** is the engine default. T3 Code sets none, so I have no source value. Using the system selection color is the natural choice.
6. **Which build and settings Will runs.** This spec assumes a release build, stock theme and default settings. T3 Code is not installed in /Applications on this Mac, so I could not check.
