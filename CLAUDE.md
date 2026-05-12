# Claude Desktop RTL Patch

## Important

After every Claude Desktop update or restart where the patch is lost, re-run:

```bash
bash /media/endlessblink/data/my-projects/ai-development/cc-linux-enhancments/claude-desktop-rtl/patch-claude-rtl.sh
```

If Claude Desktop was updated and the patch broke, restore first then re-apply:

```bash
bash patch-claude-rtl.sh restore && bash patch-claude-rtl.sh
```

## What this does

Patches Claude Desktop's Electron `app.asar` to add:
- Hebrew/Arabic RTL support via `unicode-bidi: plaintext` (pure CSS, no JS)
- Sans-serif font (AnthropicSans) for bot responses

## Key constraint

Claude Desktop updates overwrite `app.asar`, removing the patch. The backup at `app.asar.bak` persists and is never overwritten.
