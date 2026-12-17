import {
    cursorGroupLeft,
    cursorGroupRight,
    selectGroupLeft,
    selectGroupRight,
} from '@codemirror/commands';
import { Prec } from '@codemirror/state';
import { keymap } from '@codemirror/view';
import { EditorExtensionRegistry, IEditorExtensionRegistry } from '@jupyterlab/codemirror';

const emacsKeymap = keymap.of([
    { key: 'Alt-f', run: cursorGroupRight, shift: selectGroupRight, preventDefault: true },
    { key: 'Alt-b', run: cursorGroupLeft, shift: selectGroupLeft, preventDefault: true },
    // The U.S. Mac keyboard layout types these characters for Option-f and Option-b.
    { mac: 'Alt-ƒ', run: cursorGroupRight, preventDefault: true },
    { mac: 'Alt-∫', run: cursorGroupLeft, preventDefault: true },
    // It types these characters for Shift-Option-f and Shift-Option-b.
    { mac: 'Alt-Ï', run: selectGroupRight, preventDefault: true },
    { mac: 'Alt-ı', run: selectGroupLeft, preventDefault: true },
]);

/** Add the Emacs key bindings to every CodeMirror 6 editor (JupyterLab 4). */
export function addEmacsKeys(registry: IEditorExtensionRegistry): void {
    registry.addExtension({
        name: 'my-emacskeys',
        factory: () =>
            EditorExtensionRegistry.createImmutableExtension(Prec.high(emacsKeymap)),
    });
}
