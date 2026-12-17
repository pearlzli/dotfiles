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
 * Copy killed (deleted) text to the system clipboard.
 *
 * If `repeated` is true, add it to the previously killed text, unless something else has been copied since. Text killed backward goes before the previous text, so that pasting restores the original order.
 */
export function killText(text: string, repeated: boolean, backward: boolean): void {
    const previous = repeated && lastCopied === lastKilled ? lastKilled : '';
    lastKilled = backward ? text + previous : previous + text;
    lastCopied = lastKilled;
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
