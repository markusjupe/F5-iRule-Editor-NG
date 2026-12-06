# F5 BIG-IP iRule Editor & Viewer

`irule-editor.html` is a single, self-contained HTML page for writing, reading
and checking F5 BIG-IP iRules (Tcl). It needs no server, no installation and no
internet connection: open the file in a modern browser.

## Features

- **Editor:** syntax highlighting, line numbers, auto-indent, Tab/Shift+Tab
  indenting, Ctrl+/ to toggle comments, Ctrl+S to save as `.tcl`.
- **Viewer:** a read-only, highlighted view of the same source.
- **Outline:** lists the `when` event blocks and `proc` definitions; click to jump.
- **Syntax checking:** runs as you type (or on demand). Problems are listed by
  severity and marked in the line-number gutter. Click a problem to jump to it.
- **Examples:** 40 sample iRules are built in, with a short description and the
  events each one uses. Load one, or filter the list by name, event, or text.
- **Open and drop:** open a `.tcl` file with the Open button, or drag it onto
  the window.
- **Draft autosave:** your last text is kept in the browser's local storage, so
  it survives a reload.

## What the checker reports

| Severity | Examples |
|----------|----------|
| Error | Unbalanced `{ }`, `[ ]` or `" "`; malformed `when` header; non-numeric priority |
| Warning | Unknown event (or wrong case, such as `http_request`); `HTTP::` used outside `HTTP_*` events; statements outside `when`/`proc`; duplicate event with the same priority |
| Info | Command name that is not a known Tcl/iRule command (possible typo); unknown subcommand of `HTTP::`, `TCP::`, `IP::`, `LB::`, `STREAM::` or `SSL::`; `HTTP::redirect`/`respond` not followed by `return` |

The checks are static. They do not compile the rule. Always test the rule on a
lab BIG-IP (with `tmsh` or the iRule editor) before using it in production. The
event and command lists are built in and may not match every TMOS version.

## Using the editor

1. Open `irule-editor.html` in a browser.
2. Pick an example from the list, or press **New** for a blank rule.
3. Edit in **Editor** mode; check the **Problems** panel as you go.
4. Use **Viewer** for a read-only view, or **Save** to download the `.tcl` file.

## Development

The page is a single file with the CSS, the checker, the UI and the example rules
inlined. The sources are in `src/`:

- `src/template.html`: page layout and CSS
- `src/core.js`: tokenizer and static checker (no DOM, testable in Node)
- `src/ui.js`: editor, viewer, outline and examples UI
- `src/build.js`: inlines the sources and the example rules into `irule-editor.html`

To rebuild, put the example `.tcl` files and their index `README.md` in one folder
(they are in git history at commit `2477ad0`) and run:

```
git archive 2477ad0 | tar -x -C ./examples
node src/build.js ./examples irule-editor.html
```

Edit the sources in `src/` and rebuild, or edit `irule-editor.html` directly for
small changes (rebuilding will overwrite such edits).

## License

Add your license here before publishing (for example MIT or Apache-2.0).

The bundled example `mysql_proxy_l7` (a Layer 7 MySQL proxy) was originally
published by F5 Networks. Check its license terms before redistributing it. It
also stores database credentials in the rule itself, so it is a proof of concept
only.

The original collection of example iRules, from before this app, is preserved in
the git history of this repository (commit `2477ad0`).
