# Claude Desktop RTL Patch (Linux)

Add Hebrew/Arabic RTL support and sans-serif font to Claude Desktop on Linux.

## What it does

- **RTL auto-detection**: Uses CSS `unicode-bidi: plaintext` so the browser's native bidi algorithm detects Hebrew/Arabic text and renders it right-to-left automatically
- **Input box RTL**: Hebrew typing in the input box also flows RTL
- **Code blocks stay LTR**: Code, `pre`, `kbd`, and monospace elements are always left-to-right
- **Sans-serif font**: Overrides Claude's serif response font (AnthropicSerif) with AnthropicSans

## Quick start

```bash
# Apply patch
bash patch-claude-rtl.sh

# Restart Claude Desktop (fully quit from tray, then relaunch)

# To undo
bash patch-claude-rtl.sh restore
```

## Desktop shortcut

Install a clickable Desktop launcher:

```bash
bash install-desktop-launcher.sh
```

Then click **Fix Claude Desktop RTL** on the Desktop whenever Claude Desktop updates or the CSS patch disappears.

## How it works

Claude Desktop is an Electron app. The UI source lives in a compressed archive:

```
/usr/lib/claude-desktop/node_modules/electron/dist/resources/app.asar
```

The patch script:
1. Backs up the original `app.asar` to `app.asar.bak` (once, never overwrites)
2. Extracts the archive with `npx asar extract`
3. Appends CSS injection to `.vite/build/mainView.js` (the preload script that runs inside the claude.ai webview)
4. Repacks with `npx asar pack`
5. Replaces the original (requires `sudo`)

### Why mainView.js?

Claude Desktop's `index.html` is just a shell — the actual content loads from `claude.ai` inside a `WebContentsView`. The preload script (`mainView.js`) is the only code that runs inside that webview context with DOM access. Claude already uses `webFrame.insertCSS()` there for scrollbar styles, so we piggyback on the same API.

### What didn't work (and why)

| Approach | Problem |
|----------|---------|
| Inject `<script>` into `index.html` | Only runs in the outer shell, not the claude.ai webview |
| Inject `<script>` tag via `document.createElement` in preload | Blocked by CSP (Content Security Policy) |
| MutationObserver in preload for auto-detection | Fires on every keystroke in ProseMirror editor, causes freezing |
| MutationObserver with editor filtering | Still causes input lag — observer callback fires even when filtered |
| **Pure CSS `unicode-bidi: plaintext`** | **Works — browser handles bidi natively, zero JS overhead** |

## Re-patching after updates

Claude Desktop updates overwrite `app.asar`. Just re-run:

```bash
bash patch-claude-rtl.sh
```

The backup (`app.asar.bak`) persists — it's only created once.

## Requirements

- Claude Desktop for Linux (installed via .deb)
- Node.js (for `npx asar`)
- `sudo` access (files are in `/usr/lib/`)

## File locations

| File | Path |
|------|------|
| app.asar | `/usr/lib/claude-desktop/node_modules/electron/dist/resources/app.asar` |
| Backup | `/usr/lib/claude-desktop/node_modules/electron/dist/resources/app.asar.bak` |
| Preload script (inside asar) | `.vite/build/mainView.js` |
| Main window HTML (inside asar) | `.vite/renderer/main_window/index.html` |
