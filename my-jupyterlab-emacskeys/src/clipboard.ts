// Pasted if the browser doesn't allow reading the system clipboard.
let lastCopied = '';
let lastKilled = '';
let pendingWrite: Promise<void> = Promise.resolve();

/** Copy the focused editor's selection, whose text is `text`, to the system clipboard. */
export function copyText(text: string): void {
    lastCopied = text;
    document.execCommand('copy');
}

/**
 * Copy text deleted with C-k to the system clipboard.
 *
 * If `append` is true, add it to the text from the previous C-k, unless something else has been copied since.
 */
export function killText(text: string, append: boolean): void {
    lastCopied = append && lastCopied === lastKilled ? lastCopied + text : text;
    lastKilled = lastCopied;
    pendingWrite = writeText(lastCopied);
}

async function writeText(text: string): Promise<void> {
    try {
        await navigator.clipboard.writeText(text);
    } catch (error) {
        console.warn('Could not write to the clipboard.', error);
    }
}

/** Return the system clipboard's text, or the last text copied here if it's unreadable. */
export async function readText(): Promise<string> {
    await pendingWrite;
    try {
        return await navigator.clipboard.readText();
    } catch (error) {
        console.warn('Could not read the clipboard; pasting the last copied text.', error);
        return lastCopied;
    }
}
