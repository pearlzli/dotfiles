/** Add the Emacs key bindings to CodeMirror 5's default keymap (JupyterLab 3). */
export function addEmacsKeys(CodeMirror: any): void {
    // Shift extends the selection without a separate binding.
    Object.assign(CodeMirror.keyMap.default, {
        'Alt-F': 'goWordRight',
        'Alt-B': 'goWordLeft',
    });
}
