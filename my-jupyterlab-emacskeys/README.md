# my-jupyterlab-emacskeys

A JupyterLab extension that adds Emacs key bindings to notebook cells, text editor tabs, and consoles. It works in JupyterLab 3 and 4.

## Key bindings

`M-` is Option on a Mac and Alt elsewhere.

### Moving the cursor

| Key          | Action                                 |
| ------------ | -------------------------------------- |
| `M-f`, `M-b` | Move forward or back one word          |
| `M-F`, `M-B` | Move forward or back 20 characters     |
| `M-n`, `M-p` | Move down or up 10 lines               |
| `M-v`        | Page up                                |
| `M-<`, `M->` | Go to the beginning or end of the cell |

On a Mac, JupyterLab already has `C-f`, `C-b`, `C-n`, `C-p`, `C-a`, `C-e`, and `C-v`.

### Selecting

| Key     | Action                                                                                  |
| ------- | --------------------------------------------------------------------------------------- |
| `C-SPC` | Start a region, which any movement key then extends. Press it twice in a row to cancel. |
| `C-g`   | Deselect                                                                                |

Copying, editing, or clicking also ends the region.

### Copying and deleting

These all use the system clipboard.

| Key            | Action                                                           |
| -------------- | ---------------------------------------------------------------- |
| `M-w`          | Copy the selection                                               |
| `C-w`          | Cut the selection                                                |
| `C-k`          | Cut the rest of the line, or the line break at the end of a line |
| `M-d`, `M-DEL` | Cut the next or previous word                                    |
| `C-y`          | Paste                                                            |

Consecutive `C-k`, `M-d`, and `M-DEL` presses add up, so one `C-y` pastes everything they cut.

### Editing

| Key          | Action                                     |
| ------------ | ------------------------------------------ |
| `C-u`        | Undo                                       |
| `M-;`        | Comment or uncomment the line or selection |
| `M-}`, `M-{` | Indent or outdent the line or selection    |

## Things to know

- `M-w` only works if JupyterLab's `Alt W` shortcut, which closes the tab, is disabled. [jupyterlab-keymap.json](../jupyterlab-keymap.json) disables it.
- Chrome asks for permission to read the clipboard the first time you press `C-y`. Without it, `C-y` can only paste text copied or cut with the keys above.
- There is only one clipboard, not a kill ring, so `C-k`, `M-d`, and `M-DEL` replace what was on it.
- If text is selected, `C-k`, `M-d`, and `M-DEL` cut the selection, and typing replaces it.
- In JupyterLab 3, `M-;` does nothing on a line that starts inside a multiline string.
- In JupyterLab 4, moving or cutting by word stops at punctuation. In JupyterLab 3, it skips over punctuation.
- If `C-SPC` does nothing on a Mac, turn off the shortcut for switching input sources in System Settings > Keyboard > Keyboard Shortcuts > Input Sources.
- On Windows and Linux, Chrome closes the tab on `C-w`, and an extension can't override that.

## Installation

`set_up_machine.sh` symlinks `labextension/`, which contains the built extension, into JupyterLab's user extensions directory. The built files are committed, so there is nothing to build on a new machine.

## Changing key bindings

JupyterLab 3 uses CodeMirror 5 as its text editor, and JupyterLab 4 uses CodeMirror 6, so most keys are defined twice.

1. Edit both `src/codemirror5.ts` and `src/codemirror6.ts`. `C-u` is in `src/index.ts`.
1. On a new clone, run `jlpm install`.
1. Run `jlpm build`.
1. Refresh JupyterLab.
1. Commit the changes in `labextension/` along with those in `src/`. Built files have new names when their contents change, so git shows some as deleted and others as new.

If a new key does nothing, check whether a JupyterLab shortcut uses it, since those take priority. To add or change a shortcut that runs a JupyterLab command, edit [jupyterlab-keymap.json](../jupyterlab-keymap.json) instead.
