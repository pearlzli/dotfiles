import {
    cursorDocEnd,
    cursorDocStart,
    cursorGroupLeft,
    cursorGroupRight,
    cursorPageDown,
    defaultKeymap,
    selectDocEnd,
    selectDocStart,
    selectGroupLeft,
    selectGroupRight,
    selectPageDown,
} from '@codemirror/commands';
import { Prec, StateEffect, StateField, Text } from '@codemirror/state';
import { Command, EditorView, KeyBinding, keymap } from '@codemirror/view';
import { EditorExtensionRegistry, IEditorExtensionRegistry } from '@jupyterlab/codemirror';
import { copyText, killText, readText } from './clipboard';

const setMarkActive = StateEffect.define<boolean>();

/** Whether cursor movements extend the selection. */
const markActive = StateField.define<boolean>({
    create: () => false,
    update: (active, transaction) => {
        for (const effect of transaction.effects) {
            if (effect.is(setMarkActive)) return effect.value;
        }
        // Editing the text or clicking ends the region.
        const ended = transaction.docChanged || transaction.isUserEvent('select.pointer');
        return active && !ended;
    },
});

/** Start a region at the cursor, or end the region if it is active and empty. */
const setMark: Command = view => {
    const { head, empty } = view.state.selection.main;
    const active = !(view.state.field(markActive) && empty);
    view.dispatch({ selection: { anchor: head }, effects: setMarkActive.of(active) });
    return true;
};

/** End the region and deselect, or leave the key to other handlers if nothing is selected. */
const cancelMark: Command = view => {
    const { head, empty } = view.state.selection.main;
    if (empty && !view.state.field(markActive)) return false;
    view.dispatch({ selection: { anchor: head }, effects: setMarkActive.of(false) });
    return true;
};

/** Copy the selection and deselect it. */
const copyRegion: Command = view => {
    const { from, to, empty } = view.state.selection.main;
    if (!empty) {
        copyText(view.state.sliceDoc(from, to));
        cancelMark(view);
    }
    return true;
};

/** Cut the selection, or only copy it if the editor is read-only. */
const cutRegion: Command = view => {
    if (view.state.readOnly) return copyRegion(view);
    const { from, to, empty } = view.state.selection.main;
    if (!empty) {
        copyText(view.state.sliceDoc(from, to));
        view.dispatch({
            changes: { from, to },
            userEvent: 'delete.cut',
            scrollIntoView: true,
        });
    }
    return true;
};

// The editor, its text, and the cursor position just after the last C-k.
let lastKill: { view: EditorView; doc: Text; cursor: number } | undefined;

/** Cut the selection, the rest of the line, or the line break if the cursor is before it. */
const killLine: Command = view => {
    const { state } = view;
    if (state.readOnly) return false;
    const { from, empty } = state.selection.main;
    let { to } = state.selection.main;
    if (empty) {
        const lineEnd = state.doc.lineAt(from).to;
        to = from < lineEnd ? lineEnd : Math.min(from + 1, state.doc.length);
    }
    if (from === to) return true;

    const repeated =
        lastKill?.view === view && lastKill.doc.eq(state.doc) && lastKill.cursor === from;
    killText(state.sliceDoc(from, to), repeated);
    view.dispatch({
        changes: { from, to },
        userEvent: 'delete.cut',
        scrollIntoView: true,
    });
    lastKill = { view, doc: view.state.doc, cursor: from };
    return true;
};

/** Replace the selection with the clipboard's text. */
const paste: Command = view => {
    void readText().then(text => {
        if (view.state.readOnly) return;
        view.dispatch(view.state.replaceSelection(text), {
            userEvent: 'input.paste',
            scrollIntoView: true,
        });
    });
    return true;
};

const movementKeys: KeyBinding[] = [
    { key: 'Alt-f', run: cursorGroupRight, shift: selectGroupRight, preventDefault: true },
    { key: 'Alt-b', run: cursorGroupLeft, shift: selectGroupLeft, preventDefault: true },
    { key: 'Alt-<', run: cursorDocStart, shift: selectDocStart, preventDefault: true },
    { key: 'Alt->', run: cursorDocEnd, shift: selectDocEnd, preventDefault: true },
    // The U.S. Mac keyboard layout types these characters for the same keys with Option.
    { mac: 'Alt-ƒ', run: cursorGroupRight, shift: selectGroupRight, preventDefault: true },
    { mac: 'Alt-∫', run: cursorGroupLeft, shift: selectGroupLeft, preventDefault: true },
    { mac: 'Alt-¯', run: cursorDocStart, shift: selectDocStart, preventDefault: true },
    { mac: 'Alt-˘', run: cursorDocEnd, shift: selectDocEnd, preventDefault: true },
    // It types these characters for Shift-Option-f and Shift-Option-b.
    { mac: 'Alt-Ï', run: selectGroupRight, preventDefault: true },
    { mac: 'Alt-ı', run: selectGroupLeft, preventDefault: true },
];

/** Movement keys that extend the selection, and that do nothing unless the mark is active. */
const regionKeys: KeyBinding[] = [
    ...movementKeys,
    ...defaultKeymap,
    { mac: 'Ctrl-v', run: cursorPageDown, shift: selectPageDown },
]
    // Keys such as Backspace do the same thing with Shift and aren't movements.
    .filter(binding => binding.shift && binding.shift !== binding.run)
    .map(({ key, mac, win, linux, shift }) => ({
        key,
        mac,
        win,
        linux,
        run: view => view.state.field(markActive) && shift!(view),
    }));

const emacsKeys = [
    markActive,
    Prec.highest(keymap.of(regionKeys)),
    Prec.high(
        keymap.of([
            ...movementKeys,
            { key: 'Ctrl-Space', run: setMark, preventDefault: true },
            { key: 'Ctrl-g', run: cancelMark },
            { key: 'Alt-w', run: copyRegion, preventDefault: true },
            // The U.S. Mac keyboard layout types this character for Option-w.
            { mac: 'Alt-∑', run: copyRegion, preventDefault: true },
            { key: 'Ctrl-w', run: cutRegion, preventDefault: true },
            { key: 'Ctrl-k', run: killLine, preventDefault: true },
            { key: 'Ctrl-y', run: paste, preventDefault: true },
        ]),
    ),
    EditorView.domEventHandlers({
        copy: (event, view) => {
            view.dispatch({ effects: setMarkActive.of(false) });
            return false;
        },
    }),
];

/** Add the Emacs key bindings to every CodeMirror 6 editor (JupyterLab 4). */
export function addEmacsKeys(registry: IEditorExtensionRegistry): void {
    registry.addExtension({
        name: 'my-emacskeys',
        factory: () => EditorExtensionRegistry.createImmutableExtension(emacsKeys),
    });
}
