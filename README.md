# F5-iRule-Editor-NG

![Screenshot of F5 iRule Editor NG](docs/screenshot-ai-assistant.png)

## Screenshots

| AI assistant (ask a local LLM) | AI suggestion at the cursor (inline help) |
|---|---|
| ![AI assistant](docs/screenshot-ai-dialog.png) | ![AI suggestion](docs/screenshot-ai-assistant.png) |

| Examples panel with a built-in rule loaded |
|---|
| ![Examples](docs/screenshot-examples.png) |

| Find bar with Prev, Next and Bookmark all |
|---|
| ![Find](docs/screenshot-find.png) |

| Editor zoomed in, with spaces and tabs shown |
|---|
| ![Zoom and spaces and tabs](docs/screenshot-zoom-whitespace.png) |

| Compare two open tabs line by line |
|---|
| ![Compare](docs/screenshot-compare.png) |

| Line operations: duplicate, move, comment, sort, remove duplicates |
|---|
| ![Line operations](docs/screenshot-lines.png) |

| Open a built-in example from the Examples panel |
|---|
| ![Examples](docs/screenshot-examples-use.png) |

## About

`F5-iRule-Editor-NG.html` is a single, self-contained HTML page for writing, reading
and checking F5 BIG-IP iRules (Tcl). It needs no server, no installation and no
internet connection: open the file in a modern browser. It includes an editor
with syntax highlighting, a read-only viewer, find, an outline of the event blocks,
a static syntax checker, the F5 iRules reference, 229 example iRules, a data group
editor and an AI assistant.

## Features
- **Examples:** 229 sample iRules are built in (39 of our own and 190 from the F5 irules-toolbox), with a short description and the
  events each one uses. Load one, or filter the list by name, event, or text.
- **AI assistant:** asks a local model for help with iRules: write a rule from a
  request, explain, review, or fix the checker's problems. It talks to any
  OpenAI-compatible server, for example LM Studio's local server (default
  `http://localhost:1234/v1`). An API key is sent as a Bearer token when given.
  Code answers can be inserted at the cursor or replace the editor text.
- **Inline help while writing:** press Ctrl+Space in the editor to get a code
  suggestion for the cursor position. Tab accepts it, Esc dismisses it. Turn on
  "suggest code automatically after a pause" in the assistant to get suggestions
  without pressing a key.
- **Editor:** syntax highlighting, line numbers, auto-indent, Tab/Shift+Tab
  indenting, Ctrl+/ to toggle comments, Ctrl+S to save as `.tcl`.
  **Zoom** the text with Ctrl+= and Ctrl+- (Ctrl+0 resets), Ctrl + mouse wheel, or the
  − / % / + buttons in the status bar; the browser zoom is not changed.
  **Show spaces & tabs** (status bar) draws a dot for each space and an arrow for each tab.
  **Comments:** Ctrl+/ or Ctrl+Q toggles the comment on the line or the marked lines.
  **Line operations:** Ctrl+D duplicates the line(s), Ctrl+Shift+Up/Down moves them. The
  **Lines** button also sorts the marked lines (or the whole rule) A to Z or Z to A, and
  removes duplicate lines.
  **Copy selection** copies only the marked text; **Copy** copies the whole rule.
- **Log:** the Log button inserts a `log local0. "trace: "` line at the cursor, for tracing which
  events and branches run. The checker reports events that have no `log` line.
- **Print:** the Print button (or Ctrl+P) prints the rule with line numbers, in black on white.
  Only the rule is printed, not the menus or the Problems panel.
- **Cursor:** the Cursor button in the left menu sets the cursor shape (native, bar, block or
  underline), its color and its size. The choice is saved in the browser.
- **Viewer:** a read-only, highlighted view of the same source.
- **Find:** Ctrl+F opens a find bar with optional match case. Find & replace (Ctrl+H or the Replace button): replace the current match, or replace all matches at once in the editor. F3 and Shift+F3
  (or Enter and Shift+Enter in the bar) go to the next and previous match.
- **Autocomplete:** after `when`, type the first letters of an event name and
  press Enter or Tab to insert the full event block.
- **Data group editor:** create, edit and delete data groups (string, integer or
  ip type) and show each one as a `tmsh` object. Insert `class match` or
  `class lookup` statements. Data groups are saved in the browser.
  **CIDR helper** (ip type): checks each address, network and range, clears host bits in
  networks, turns ranges such as `10.0.0.1-10.0.0.20` into CIDR blocks, and reports how many
  addresses are covered. Apply changes the records; Save keeps them.
- **Outline:** lists the `when` event blocks and `proc` definitions; click to jump.
- **Reference:** the F5 iRules reference topics: all 152 events and the global
  commands (click to insert).
- **Syntax checking:** runs as you type (or on demand). Problems are listed by
  severity and marked in the line-number gutter. Click a problem to jump to it.
- **Tabs:** several iRules can be open at once, each in its own tab. New (or the +
  button) opens a blank tab, Open adds the file in a new tab, and a tab shows an
  unsaved mark until it is saved. Close a tab with its × button; closing an unsaved
  tab asks first.
- **Compare:** the Compare button shows the differences between two open tabs, line by
  line: added lines in green, removed lines in red, with three lines of context.
- **Metadata:** the Metadata button opens a form for Created by, Date, Version,
  Change-ID, Modified by and Description. They are written as Tcl comments at the top
  of the rule, between `# --- begin metadata ---` and `# --- end metadata ---`. Opening the
  form again loads the values, and saving replaces the block.
- **SHA-256 checksum:** the Checksum button writes the SHA-256 of the rule as the first
  line (`# SHA-256: ...`), computed over the rest of the text. Press it again to
  verify. A dialog shows **Verified** when the rule is unchanged, **Differs** when it
  changed (the changed characters are shown in red), or **No checksum**. The stored
  checksum is only written after you click Update or Add.
- **Open and drop:** open a `.tcl` file with the Open button, or drag it onto
  the window.
- **Encoding:** always UTF-8. A byte-order mark is removed when a file is opened, and
  files are saved as UTF-8 without BOM, so Linux Tcl does not see stray characters.
  If a file is not valid UTF-8, the bad bytes are replaced and you get a warning.
- **Draft autosave:** your last text is kept in the browser's local storage, so
  it survives a reload.
## AI assistant and CORS

**The LLM API HTTP server must enable CORS.** The app runs in the browser and
calls the server directly, so the server has to allow cross-origin requests. In
LM Studio, enable CORS in the server settings before you start the server. If the
app reports "Could not reach" for a server that is running, CORS is the first
thing to check.

Answers from the model are not checked by the app. Test every rule on a lab BIG-IP.

## What the checker reports

| Severity | Examples |
|----------|----------|
| Error | Unbalanced `{ }`, `[ ]` or `" "`; malformed `when` header; non-numeric priority |
| Warning | Unknown event (or wrong case, such as `http_request`); deprecated event or command (`AUTH_SUCCESS`, `NAME::lookup`); `HTTP::` used outside `HTTP_*` events; statements outside `when`/`proc`; duplicate event with the same priority; `class` command naming a data group that is not in the Data groups editor (or wrong case); a command named in a security advisory: `PSC::ip_address` (K000163939, CVE-2026-120285; the warning also fires for the text inside a quoted string) |
| Info | Command name that is not a known Tcl/iRule command (possible typo); unknown subcommand of `HTTP::`, `TCP::`, `IP::`, `LB::`, `STREAM::` or `SSL::`; `HTTP::redirect`/`respond` not followed by `return`; event with no `log` command; `findstr` (check its offset); comparison on `HTTP::` request data without `tolower` or `-nocase` |

The checks are static. They do not compile the rule. Always test the rule on a
lab BIG-IP (with `tmsh` or the iRule editor) before using it in production. The
event and command lists come from the F5 iRules reference and may not match every
TMOS version. Namespaces not in the reference are reported as info.

## Using the editor

1. Open `F5-iRule-Editor-NG.html` in a browser.
2. Pick an example from the list, or press **New** for a blank rule.
3. Edit in **Editor** mode; check the **Problems** panel as you go.
4. Use **Viewer** for a read-only view, or **Save** to download the `.tcl` file.

## Development

The repository holds only the app: `F5-iRule-Editor-NG.html` is the complete page, with
its CSS, checker, UI and example rules inlined. Edit that file directly. The
build sources are not kept in this repository.

## Trademarks

F5, BIG-IP and iRules are trademarks of F5, Inc. in the United States and other
countries. This project is not affiliated with, sponsored by, or endorsed by F5,
Inc.

## License

F5-iRule-Editor-NG is licensed under the MIT License. Copyright (c) 2026 Markus Jupe.
See [LICENSE](LICENSE) for the full text.

### Third-party examples

Examples 40 to 229 are taken from [f5devcentral/irules-toolbox](https://github.com/f5devcentral/irules-toolbox)
(folder `20LinesOrLess`), which is published under the MIT License. They are
copied as `.tcl` files, and customer-specific names and public addresses were
replaced with documentation placeholders (RFC 5737 addresses and `example.*` names).
A few log lines were changed so that they no longer write passwords or e-mail
addresses. The original copyright notice:

> MIT License
>
> Copyright (c) 2020 F5
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

