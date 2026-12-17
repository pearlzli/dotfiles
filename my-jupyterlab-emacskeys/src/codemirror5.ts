import { copyText, killText, readText } from './clipboard';

/** Start a region at the cursor, or end the region if it is active and empty. */
function setMark(cm: any): void {
    const wasActive = cm.getExtending();
    const wasEmpty = !cm.somethingSelected();
    deactivateMark(cm);
    cm.setCursor(cm.getCursor());
    if (wasActive && wasEmpty) return;

    // While extending is on, every cursor movement extends the selection.
    cm.setExtending(true);
    for (const event of ['change', 'mousedown', 'copy']) cm.on(event, deactivateMark);
}

/** Make cursor movements stop extending the selection. */
function deactivateMark(cm: any): void {
    cm.setExtending(false);
    for (const event of ['change', 'mousedown', 'copy']) cm.off(event, deactivateMark);
}

/** End the region and deselect. */
function deselect(cm: any): void {
    deactivateMark(cm);
    cm.setCursor(cm.getCursor());
}

/** Copy the selection and deselect it. */
function copyRegion(cm: any): void {
    if (!cm.somethingSelected()) return;
    copyText(cm.getSelection());
    deselect(cm);
}

/** Cut the selection, or only copy it if the editor is read-only. */
function cutRegion(cm: any): void {
    if (!cm.somethingSelected()) return;
    if (cm.isReadOnly()) return copyRegion(cm);
    copyText(cm.getSelection());
    cm.replaceSelection('', 'end', 'cut');
}

// The editor, its edit count, and the cursor position just after the last C-k.
let lastKill: { cm: any; generation: number; cursor: any } | undefined;

/** Cut the selection, the rest of the line, or the line break if the cursor is before it. */
function killLine(cm: any): void {
    if (cm.isReadOnly()) return;
    const from = cm.getCursor('from');
    let to = cm.getCursor('to');
    if (!cm.somethingSelected()) {
        const lineEnd = cm.getLine(from.line).length;
        const atLineEnd = from.ch === lineEnd;
        to = atLineEnd ? { line: from.line + 1, ch: 0 } : { line: from.line, ch: lineEnd };
        // Keep the position inside the text if this is the last line.
        to = cm.clipPos(to);
    }
    const text = cm.getRange(from, to);
    if (!text) return;

    const repeated =
        lastKill?.cm === cm &&
        cm.isClean(lastKill!.generation) &&
        lastKill!.cursor.line === from.line &&
        lastKill!.cursor.ch === from.ch;
    killText(text, repeated);
    cm.replaceRange('', from, to, '+delete');
    lastKill = { cm, generation: cm.changeGeneration(), cursor: from };
}

/** Replace the selection with the clipboard's text. */
async function paste(cm: any): Promise<void> {
    const text = await readText();
    if (!cm.isReadOnly()) cm.replaceSelection(text, 'end', 'paste');
}

/** Add the Emacs key bindings to CodeMirror 5's default keymap (JupyterLab 3). */
export function addEmacsKeys(CodeMirror: any): void {
    Object.assign(CodeMirror.keyMap.default, {
        // Shift extends the selection without a separate binding.
        'Alt-F': 'goWordRight',
        'Alt-B': 'goWordLeft',
        // CodeMirror 5 names keys without Shift applied, so these are M-< and M->.
        'Shift-Alt-,': 'goDocStart',
        'Shift-Alt-.': 'goDocEnd',
        'Ctrl-Space': setMark,
    });

    // Keymaps added to the editor itself take priority over its keyMap and extraKeys options.
    CodeMirror.defineInitHook((cm: any) => {
        cm.addKeyMap({
            // CodeMirror's emacs keymap doesn't use the system clipboard for these keys.
            'Alt-W': () => copyRegion(cm),
            'Ctrl-W': () => cutRegion(cm),
            'Ctrl-K': () => killLine(cm),
            // JupyterLab binds Ctrl-G to search in each notebook cell's extraKeys option.
            'Ctrl-G': () => {
                // Other keymaps, such as CodeMirror's emacs keymap, have their own Ctrl-G.
                if (cm.getOption('keyMap') !== 'default') return CodeMirror.Pass;
                deselect(cm);
            },
        });

        // JupyterLab binds Ctrl-Y to redo in a keymap that it adds to the editor later.
        // This event fires before any keymap is used, and preventDefault skips them all.
        cm.on('keydown', (_: any, event: KeyboardEvent) => {
            if (CodeMirror.keyName(event) !== 'Ctrl-Y') return;
            event.preventDefault();
            void paste(cm);
        });
    });
}
