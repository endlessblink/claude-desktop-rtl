#!/usr/bin/env bash
#
# patch-claude-rtl.sh — Add Hebrew/Arabic RTL support to Claude Desktop (Linux)
#
# Usage:
#   bash patch-claude-rtl.sh          # Apply RTL patch
#   bash patch-claude-rtl.sh restore  # Restore original
#
# Re-run after every Claude Desktop update.

set -euo pipefail

ASAR_PATH="/usr/lib/claude-desktop/node_modules/electron/dist/resources/app.asar"
BACKUP_PATH="${ASAR_PATH}.bak"
WORK_DIR="/tmp/claude-rtl-patch-$$"
MAIN_VIEW=".vite/build/mainView.js"
trap 'rm -rf "$WORK_DIR"' EXIT

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[✓]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; exit 1; }

copy_as_root() {
    local source="$1"
    local dest="$2"

    if sudo -n true 2>/dev/null; then
        sudo cp "$source" "$dest"
        return
    fi

    if [[ -t 0 ]]; then
        sudo cp "$source" "$dest"
        return
    fi

    if command -v pkexec &>/dev/null; then
        pkexec cp "$source" "$dest"
        return
    fi

    error "Need administrator permission to replace $dest. Run this from a terminal or use the desktop launcher."
}

check_deps() {
    command -v npx &>/dev/null || error "npx not found. Install Node.js first: https://nodejs.org"
    [[ -f "$ASAR_PATH" ]] || error "Claude Desktop not found at $ASAR_PATH"
}

restore() {
    if [[ -f "$BACKUP_PATH" ]]; then
        copy_as_root "$BACKUP_PATH" "$ASAR_PATH"
        info "Restored original app.asar from backup"
    else
        error "No backup found at $BACKUP_PATH"
    fi
}

patch() {
    if [[ ! -f "$BACKUP_PATH" ]]; then
        copy_as_root "$ASAR_PATH" "$BACKUP_PATH"
        info "Backed up original to $BACKUP_PATH"
    else
        warn "Backup already exists, skipping backup"
    fi

    mkdir -p "$WORK_DIR"
    npx asar extract "$ASAR_PATH" "$WORK_DIR/app" 2>/dev/null
    info "Extracted app.asar"

    local view_file="$WORK_DIR/app/$MAIN_VIEW"
    [[ -f "$view_file" ]] || error "mainView.js not found in extracted archive"

    if grep -q "claude-rtl-patch" "$view_file" 2>/dev/null; then
        warn "Existing RTL patch found; replacing it in the current app.asar"
        node - "$view_file" <<'NODE_EOF'
const fs = require('fs');
const file = process.argv[2];
let source = fs.readFileSync(file, 'utf8');
const start = source.indexOf('\n/* claude-rtl-patch');
if (start !== -1) {
  source = source.slice(0, start).replace(/\s*$/, '\n');
}
fs.writeFileSync(file, source);
NODE_EOF
    fi

    # Use native browser bidi handling. CSS does most of the work; the tiny
    # child-list-only observer adds dir=auto to newly rendered message blocks.
    cat >> "$view_file" <<'PATCH_EOF'

/* claude-rtl-patch v7: Hebrew/English bidi support */
(() => {
  const css = `
/* Auto-detect text direction from first strong character (W3C bidi algorithm) */
p, li, h1, h2, h3, h4, h5, h6, blockquote, td, th, dt, dd,
.whitespace-pre-wrap,
[dir="auto"],
[data-testid*="message"],
[class*="message"],
[class*="prose"],
[class*="markdown"],
[class*="response"] {
  unicode-bidi: plaintext !important;
  text-align: start !important;
}

/* Input box: auto-detect direction while typing */
.ProseMirror[contenteditable],
[contenteditable="true"],
textarea,
input[type="text"],
input[type="search"] {
  unicode-bidi: plaintext !important;
  text-align: start !important;
}
.ProseMirror[contenteditable] p,
[contenteditable="true"] p {
  unicode-bidi: plaintext !important;
  text-align: start !important;
}

/* Keep code blocks always LTR */
pre, code, kbd, samp, .font-mono, .code-block,
pre *, code *, .code-block * {
  unicode-bidi: normal !important;
  direction: ltr !important;
  text-align: left !important;
}

/* Bot responses: use sans-serif font instead of AnthropicSerif */
[class*="font-claude"] p, [class*="font-claude"] li,
[class*="font-claude"] h1, [class*="font-claude"] h2,
[class*="font-claude"] h3, [class*="font-claude"] h4,
[class*="font-claude"] h5, [class*="font-claude"] h6,
[class*="font-claude"] blockquote, [class*="font-claude"] td,
[class*="font-claude"] th, [class*="font-claude"] dt,
[class*="font-claude"] dd, [class*="font-claude"],
.font-claude-message, .font-claude-message * {
  font-family: "AnthropicSans", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif !important;
}
`;

  try {
    if (typeof r !== "undefined" && r.webFrame) {
      r.webFrame.insertCSS(css, { cssOrigin: "author" });
      return;
    }
  } catch (_) {}

  try {
    const electron = typeof require === "function" ? require("electron") : null;
    electron?.webFrame?.insertCSS(css, { cssOrigin: "author" });
  } catch (_) {}

  const selector = `
    p, li, h1, h2, h3, h4, h5, h6, blockquote, td, th, dt, dd,
    .whitespace-pre-wrap,
    [data-testid*="message"],
    [class*="message"],
    [class*="prose"],
    [class*="markdown"],
    [class*="response"],
    .ProseMirror[contenteditable],
    [contenteditable="true"],
    textarea,
    input[type="text"],
    input[type="search"]
  `;

  const applyDirAuto = (root = document) => {
    try {
      root.querySelectorAll(selector).forEach((el) => {
        if (el.closest?.('pre, code, kbd, samp, .font-mono, .code-block')) return;
        if (!el.hasAttribute('dir')) el.setAttribute('dir', 'auto');
      });
    } catch (_) {}
  };

  const start = () => {
    applyDirAuto();
    let queued = false;
    new MutationObserver(() => {
      if (queued) return;
      queued = true;
      requestAnimationFrame(() => {
        queued = false;
        applyDirAuto();
      });
    }).observe(document.documentElement, { childList: true, subtree: true });
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start, { once: true });
  } else {
    start();
  }
})();
PATCH_EOF

    info "Injected RTL patch v7 (CSS + dir=auto support) into mainView.js"

    npx asar pack "$WORK_DIR/app" "$WORK_DIR/app.asar" 2>/dev/null
    info "Repacked app.asar"

    copy_as_root "$WORK_DIR/app.asar" "$ASAR_PATH"
    info "Installed patched app.asar"

    info "Cleaned up temp files"

    echo ""
    info "RTL patch applied! Restart Claude Desktop to see the changes."
    echo -e "    ${YELLOW}Tip:${NC} Run 'bash $0 restore' to undo the patch"
}

check_deps

case "${1:-}" in
    restore|undo|revert)
        restore
        ;;
    *)
        patch
        ;;
esac
