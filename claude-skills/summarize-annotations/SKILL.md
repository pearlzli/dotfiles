---
name: summarize-annotations
description: Summarize the user's color-coded Acrobat annotations on a PDF (their questions and critiques of a paper), e.g. for writing a referee report. Use when the user asks to summarize, collect, or list their annotations, highlights, or comments on a paper.
argument-hint: "<PDF path>"
---

# Summarize PDF annotations

The user reads research papers in Acrobat (on Mac, iPad, and iPhone) and annotates them with highlights (often with comments, sometimes with replies) and handwritten ink drawings. The summary often feeds a referee report, so it must contain the user's thoughts only. Never add your own reading, critiques, or explanations of the paper.

## 1. Color code

| Color | Meaning | Summarized? |
|---|---|---|
| Red | Things the user doesn't understand | Yes |
| Green | Critiques and suggestions | Yes |
| Blue | Clarifications for the user's own understanding | No |
| Yellow | Generally important passages | No |

Summarize only red and green annotations. Blue and yellow ones are for the user's own reading, so leave them out of the summary.

## 2. Extract the annotations

Run the extraction script in this skill's base directory, quoting both paths:

```
uv run "<skill dir>/extract_annotations.py" "<PDF path>" "<scratchpad>/annotation-images"
```

It prints a JSON list with one record per annotation, in page order and then top to bottom. Each record has these fields:

- `page`, `label`: the 1-based page number, and the printed page label if the PDF has one.
- `type`: e.g. `Highlight`, `Underline`, `Text` (a sticky note), `FreeText`, or `Ink`.
- `color`, `category`: the hex color, and `red`, `green`, `blue`, `yellow`, or `other` from its hue.
- `text`: for highlights and other text markup, the words under the markup.
- `comment`, `replies`: the annotation's note, and the notes replying to it.
- `image`, `nearby_text` (Ink only): a PNG of the drawing with its surroundings, and the page words in that area.

Then check the results:

- If the script reports that the file doesn't exist or isn't a PDF, tell the user and stop.
- If there are no red or green annotations, say so (with the counts per color) and stop.
- If any annotations are `other`, list each one's hex color, page, and text or comment, and ask the user which color it is meant to be before summarizing.

## 3. Read ink drawings

Read the PNG of each red or green ink annotation; skip blue and yellow ones.

- Transcribe any handwriting.
- Work out what the drawing marks, e.g. a circled equation, an arrow linking two passages, or a question mark beside a sentence. Use `nearby_text` and the PNG to identify the marked text.
- If a drawing can't be read, say so rather than guessing.

## 4. Summarize in chat

Write two sections, in this order, skipping one if it's empty:

- `Red: questions and unclear points`
- `Green: critiques and suggestions`

Within each section:

- Condense, merging related notes into one bullet.
- End each bullet with its pages in parentheses, e.g. `(p. 4)` or `(pp. 4, 7)`. Use the printed page labels when the PDF has them.
- Build each bullet from the user's comments and replies. A highlight with no comment contributes its passage: in red, as something the user didn't understand; in green, as a passage the user flagged for critique.
- Keep the user's terms, notation, and hedges. A question stays a question.

Report only what the annotations say:

- Don't add critiques, answer the red questions, explain the paper, or assess it.
- Don't read the paper beyond the highlighted text and the words near ink drawings needed to make a note intelligible.
- Don't sharpen or soften the user's points.

## 5. Copy the summary to the clipboard

Copy the Red and Green sections, exactly as printed in chat, to the macOS clipboard as Markdown. Pass the text on stdin with a quoted heredoc so nothing in it is expanded:

```
pbcopy <<'EOF'
<summary>
EOF
```

Leave out the uncertainties and the counts from step 6; they are for checking the summary, not for pasting into a report. Tell the user the summary is on the clipboard.

## 6. Report back

After the summary:

- Under the heading `Claude's uncertainties in this summary`, list anything you weren't sure of while summarizing (illegible handwriting, comments whose meaning was unclear, highlights you grouped together) with its page. The heading names Claude so these notes aren't mistaken for the user's red questions about the paper.
- Give a one-line count of annotations per color, e.g. `Red 5 · Green 8 · Blue 3 · Yellow 12 · Other 0`, so the user can check that nothing was dropped or misclassified.
