# Focus Split 1.1.0

Give the editor you’re using more room while keeping the other one visible. Choose **one percentage** for every file and preview. The default is **75%** of the width for side-by-side editors or **75%** of the height for stacked editors.

[Download focus-split-1.1.0.vsix](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FocusSplit/focus-split-1.1.0.vsix) · [View source](./extension/extension.js) · [Back to Toolbox](../)

![A Markdown file and its preview switch between 75/25 and 25/75 as focus moves.](./demo.svg)

## Install or update

1. Download the VSIX above. In **VS Code 1.90 or later (1.x)**, press **F1**.
2. Run **Extensions: Install from VSIX…** and select `focus-split-1.1.0.vsix`. Restart the extension host if prompted.
3. Click **Focus Split** in the status bar. Choose **Set Active Size** and enter a whole number from **50 to 95**. If you used 1.0, your existing percentage carries over.

## Try it

Open a Markdown file and run **Markdown: Open Preview to the Side**. Click the preview, then the source. The wider side follows your focus. To try a vertical split, start with one editor and run **View: Split Editor Down**.

Focus Split follows the active tab group, so a preview, notebook, or custom editor can get the same share as a text editor. It works with exactly two groups in one row or column. It skips nested layouts and larger arrangements. VS Code’s minimum editor dimensions can limit the actual split.

## Controls

Click **Focus Split** in the status bar or press **F1** and search for **Focus Split**. Each shortcut is a two-step chord. Release the first combination before pressing the second. On macOS, use **Cmd** for **Ctrl** and **Option** for **Alt**.

| Command | Windows / Linux | Action |
| --- | --- | --- |
| **Toggle Auto Resize** | `Ctrl+K` then `Ctrl+Alt+F` | Turn resizing off or on. Turning it off restores the previous divider by default. |
| **Set Active Size** | `Ctrl+K` then `Ctrl+Alt+W` | Set the percentage for both directions and all editor types. |
| **Equalize Once** | `Ctrl+K` then `Ctrl+Alt+E` | Split evenly without changing your preference. Auto resize resumes on the next group switch if enabled. |
| **Set Resize Delay** | Status bar or **F1** | Wait 0–2000 ms after a focus change. The default is 100 ms. |

You can drag the divider manually. It stays put until you switch groups or change a Focus Split setting. To keep the current divider when turning off auto resize, uncheck **Focus Split › Restore On Disable** in Settings.

## Settings

Search for `@ext:local-tools.focus-split` in Settings. These preferences apply across windows in the current profile.

| Setting | Default | Purpose |
| --- | --- | --- |
| `focusSplit.activeWidth` | `75` | One percentage for width and height. Use `50` to keep equal shares. |
| `focusSplit.resizeDelay` | `100` | Time in milliseconds for focus to settle. |
| `focusSplit.enabled` | `true` | Follow focus automatically. |
| `focusSplit.restoreOnDisable` | `true` | Return to the original split when turning off auto resize. |

Focus Split remembers the divider in each window before it starts resizing. It restores that proportion only for the same pair and direction during the current session. Closing or adding a group clears the saved split. For a reliable reset before uninstalling, turn off auto resize first.

## Source and tests

The package includes the [extension code](./extension/extension.js) and [manifest](./extension/package.json). Run `node test.js` from the FocusSplit folder to exercise the commands and layout logic with a simulated VS Code API. The tests need no additional packages.

[Previous version (1.0.0)](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FocusSplit/focus-split-1.0.0.vsix)
