import { JupyterFrontEnd, JupyterFrontEndPlugin } from '@jupyterlab/application';
import * as jupyterlabCodemirror from '@jupyterlab/codemirror';

// JupyterLab 3 exports ICodeMirror and JupyterLab 4 exports IEditorExtensionRegistry.
// The one that the running version lacks is undefined.
const { ICodeMirror, IEditorExtensionRegistry } = jupyterlabCodemirror as any;

const plugin: JupyterFrontEndPlugin<void> = {
    id: 'my-jupyterlab-emacskeys:plugin',
    autoStart: true,
    requires: [IEditorExtensionRegistry ?? ICodeMirror],
    activate: async (app: JupyterFrontEnd, service: any) => {
        if (IEditorExtensionRegistry) {
            // Import on demand because JupyterLab 3 doesn't provide the CodeMirror 6 packages.
            const { addEmacsKeys } = await import('./codemirror6');
            addEmacsKeys(service);
        } else {
            const { addEmacsKeys } = await import('./codemirror5');
            addEmacsKeys(service.CodeMirror);
        }

        // Use the command behind Edit > Undo, so C-u shares its undo history.
        // In a notebook, it undoes edits to the active cell's text.
        app.commands.addKeyBinding({
            command: 'editmenu:undo',
            keys: ['Ctrl U'],
            selector: IEditorExtensionRegistry ? '.cm-editor' : '.CodeMirror',
        });
    },
};

export default plugin;
