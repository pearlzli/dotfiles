import {
    cursorCharLeft,
    cursorCharRight,
    cursorDocEnd,
    cursorDocStart,
    cursorGroupLeft,
    cursorGroupRight,
    cursorLineDown,
    cursorLineUp,
    cursorPageDown,
    cursorPageUp,
    defaultKeymap,
    indentLess,
    indentMore,
    selectCharLeft,
    selectCharRight,
    selectDocEnd,
    selectDocStart,
    selectGroupLeft,
    selectGroupRight,
    selectLineDown,
    selectLineUp,
    selectPageDown,
    selectPageUp,
    toggleComment,
} from '@codemirror/commands';
import { Prec, StateEffect, StateField, Text } from '@codemirror/state';
import {
    Command,
    EditorView,
    KeyBinding,
    keymap,
    runScopeHandlers,
} from '@codemirror/view';
import { EditorExtensionRegistry, IEditorExtensionRegistry } from '@jupyterlab/codemirror';
import { base, shift } from 'w3c-keyname';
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

// The editor, its text, and the cursor position just after the last kill.
let lastKill: { view: EditorView; doc: Text; cursor: number } | undefined;

/** Cut the selection, or the text between the cursor and `target` if nothing is selected. */
function kill(view: EditorView, target: number): boolean {
    const { state } = view;
    if (state.readOnly) return false;
    const { from, to, head, empty } = state.selection.main;
    const backward = empty && target < head;
    const changes = empty
        ? { from: Math.min(head, target), to: Math.max(head, target) }
        : { from, to };
    if (changes.from === changes.to) return true;

    const repeated =
        lastKill?.view === view && lastKill.doc.eq(state.doc) && lastKill.cursor === head;
    killText(state.sliceDoc(changes.from, changes.to), repeated, backward);
    view.dispatch({ changes, userEvent: 'delete.cut', scrollIntoView: true });
    lastKill = { view, doc: view.state.doc, cursor: changes.from };
    return true;
}

/** Kill the rest of the line, or the line break if the cursor is before it. */
const killLine: Command = view => {
    const { doc, selection } = view.state;
    const { head } = selection.main;
    const lineEnd = doc.lineAt(head).to;
    return kill(view, head < lineEnd ? lineEnd : Math.min(head + 1, doc.length));
};

/** Return a command that kills to the end of the next word or the start of the previous one. */
function killWord(forward: boolean): Command {
    return view => {
        const { main } = view.state.selection;
        return kill(view, view.moveByGroup(main, forward).head);
    };
}

/** Return a command that runs `command` `count` times. */
function repeat(command: Command, count: number): Command {
    return view => {
        for (let i = 0; i < count; i++) command(view);
        return true;
    };
}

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

/** Keys that move the cursor. `shift` is the version of `run` that extends the selection. */
const movementKeys: KeyBinding[] = [
    { key: 'Alt-f', run: cursorGroupRight, shift: selectGroupRight },
    { key: 'Alt-b', run: cursorGroupLeft, shift: selectGroupLeft },
    { key: 'Alt-F', run: repeat(cursorCharRight, 20), shift: repeat(selectCharRight, 20) },
    { key: 'Alt-B', run: repeat(cursorCharLeft, 20), shift: repeat(selectCharLeft, 20) },
    { key: 'Alt-n', run: repeat(cursorLineDown, 10), shift: repeat(selectLineDown, 10) },
    { key: 'Alt-p', run: repeat(cursorLineUp, 10), shift: repeat(selectLineUp, 10) },
    { key: 'Alt-v', run: cursorPageUp, shift: selectPageUp },
    { key: 'Alt-<', run: cursorDocStart, shift: selectDocStart },
    { key: 'Alt->', run: cursorDocEnd, shift: selectDocEnd },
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

const editingKeys: KeyBinding[] = [
    { key: 'Ctrl-Space', run: setMark },
    { key: 'Ctrl-g', run: cancelMark },
    { key: 'Alt-w', run: copyRegion },
    { key: 'Ctrl-w', run: cutRegion },
    { key: 'Ctrl-k', run: killLine },
    { key: 'Alt-d', run: killWord(true) },
    { key: 'Alt-Backspace', run: killWord(false) },
    { key: 'Ctrl-y', run: paste },
    { key: 'Alt-;', run: toggleComment },
    { key: 'Alt-}', run: indentMore },
    { key: 'Alt-{', run: indentLess },
];

const isMac = /Mac/.test(navigator.platform);

/** Handle Option combinations on a Mac by the key pressed, not the character it types. */
function handleOptionKey(event: KeyboardEvent, view: EditorView): boolean {
    if (!isMac || !event.altKey || event.ctrlKey || event.metaKey) return false;
    const { keyCode, shiftKey } = event;
    const key = (shiftKey ? shift : base)[keyCode];
    if (!key || key === event.key) return false;
    const translated = new KeyboardEvent('keydown', {
        key,
        keyCode,
        shiftKey,
        altKey: true,
    });
    return runScopeHandlers(view, translated, 'editor');
}

const emacsKeys = [
    markActive,
    Prec.highest(EditorView.domEventHandlers({ keydown: handleOptionKey })),
    Prec.highest(keymap.of(regionKeys)),
    Prec.high(
        keymap.of(
            [...movementKeys.map(({ key, run }) => ({ key, run })), ...editingKeys].map(
                binding => ({ ...binding, preventDefault: binding.run !== cancelMark }),
            ),
        ),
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
