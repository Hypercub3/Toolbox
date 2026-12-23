# Focus Split 1.0.0

Give the VS Code editor you’re using more room. Click your Markdown source to write, then click the preview to read. The active column gets 75% of the editor area by default, and the other column stays visible.

[Download focus-split-1.0.0.vsix](https://github.com/Hypercub3/Toolbox/raw/refs/heads/main/FocusSplit/focus-split-1.0.0.vsix) · [View source](./extension/extension.js) · [Back to Toolbox](../)

![Animated illustration of a Markdown file and its preview. The divider moves from a 75/25 split to a 25/75 split when the preview gets focus, then moves back.](./demo.svg)

## Install

1. Download the VSIX above. Keep the `.vsix` extension.
2. In **Visual Studio Code 1.90 or later** (1.x), open the Command Palette with **F1**.
3. Run [**Extensions: Install from VSIX…**](https://code.visualstudio.com/docs/configure/extensions/extension-marketplace#_install-from-a-vsix) and select `focus-split-1.0.0.vsix`. Restart the extension host if prompted.

## Try it with Markdown

1. Open a Markdown file and run **Markdown: Open Preview to the Side** from the Command Palette. On Windows, press **Ctrl+K**, then **V**.
2. Click inside the source, then the preview. On Windows, **Ctrl+1** and **Ctrl+2** also switch between the two groups.

The same behavior works with two ordinary files in side-by-side editor groups. Focus Split leaves stacked groups and layouts with more than two groups alone. VS Code’s minimum column widths can limit the split in narrow windows.

## Adjust the split

| Command Palette command | What it does |
| --- | --- |
| **Focus Split: Set Active Width** | Enter a whole number from 50 to 95. For a 70/30 split, enter `70`. |
| **Focus Split: Toggle Auto Resize** | Pause or resume resizing. Pausing leaves the divider where it is. |

To return to equal columns, set the active width to `50`. To adjust the divider manually, pause auto resize first. Both settings apply across windows in the current VS Code profile.

The [extension code](./extension/extension.js) and [manifest](./extension/package.json) are copied directly from the VSIX.
