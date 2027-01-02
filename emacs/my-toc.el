;;; my-toc.el --- RefTeX-style table of contents for code, Markdown, and BibTeX buffers  -*- lexical-binding: t; -*-

;;; Commentary:

;; `my-toc' shows a table of contents of the current buffer in a window on the left, formatted and navigated like RefTeX's table of contents.
;; Its entries come from the buffer's imenu index.

;; In Julia, Python, and Emacs Lisp buffers, `my-toc-use-sections-index' replaces the imenu index with one that nests the major mode's top-level definitions in sections and subsections.
;; A section header is a comment title between two comment lines of 3 or more = characters, and a subsection header the same with - characters.
;; Markdown and BibTeX buffers use their major modes' own indexes of headings and citation keys.

;; Keys in the table of contents:
;; - n, p: move to the next or previous entry
;; - SPC: show the entry in the source window
;; - TAB: jump to the entry
;; - RET: jump to the entry and close the table of contents
;; - l: show or hide definitions
;; - f: turn follow mode on or off
;; - r: rescan
;; - q: close the table of contents
;; - ?: describe the mode and its keys

;;; Code:

;; =========================================================
;; Index of sections, subsections, and definitions
;; =========================================================

;; Major mode's own imenu index function, which supplies the definitions
;; The table of contents buffer also uses RefTeX's faces, indentation, and highlights
(require 'imenu)
(require 'reftex)
(defvar my-toc-definitions-function nil
  "Function returning the major mode's imenu index of definitions.
It returns the index of the current buffer.")
(make-variable-buffer-local 'my-toc-definitions-function)

;; Find section headers (ruled with =) and subsection headers (ruled with -)
(defun my-toc--header-regexp (rule-char)
  "Return a regexp matching a comment title ruled with RULE-CHAR.
The title is a comment line between two comment lines of
RULE-CHAR characters.  Group 1 of the regexp matches the title."
  (let* ((prefix (concat (regexp-quote (substring comment-start 0 1)) "+[ \t]*"))
         (rule (concat prefix (regexp-quote rule-char) "\\{3,\\}[ \t]*\n")))
    (concat "^" rule prefix "\\(.*?\\)[ \t]*\n" rule)))
(defun my-toc--headers ()
  "Return the section and subsection headers in the current buffer.
Each header is a list (KIND TITLE POSITION)."
  (let (headers)
    (save-excursion
      (dolist (spec '((section . "=") (subsection . "-")))
        (goto-char (point-min))
        (let ((regexp (my-toc--header-regexp (cdr spec))))
          (while (re-search-forward regexp nil t)
            (push (list (car spec) (match-string-no-properties 1) (match-beginning 0))
                  headers)))))
    headers))

;; Find top-level definitions in the major mode's own index
(defun my-toc--position (position)
  "Return POSITION, an imenu index position, as a buffer position.
Return nil if POSITION isn't an imenu index position."
  (cond ((markerp position) (marker-position position))
        ((integerp position) position)
        ((overlayp position) (overlay-start position))))
(defun my-toc--flatten (index)
  "Return the entries of imenu INDEX with their category submenus removed."
  (let (entries)
    (dolist (entry index)
      (if (imenu--subalist-p entry)
          (setq entries (append (reverse (my-toc--flatten (cdr entry))) entries))
        (push entry entries)))
    (nreverse entries)))
(defun my-toc--definitions ()
  "Return the definitions in the current buffer that aren't indented.
Each definition is a list (definition NAME POSITION)."
  (let (definitions)
    (save-excursion
      (dolist (entry (my-toc--flatten (funcall my-toc-definitions-function)))
        (let ((position (my-toc--position (cdr entry))))
          (when position
            (goto-char position)
            (when (= (current-indentation) 0)
              (push (list 'definition (car entry) position) definitions))))))
    definitions))

;; Nest definitions in subsections and sections, with each header's position in a "." entry
(defun my-toc-imenu-index ()
  "Return an imenu index of sections, subsections, and definitions.
The index covers the current buffer's sections, subsections, and
top-level definitions, nested by position."
  (let ((items (sort (append (my-toc--headers) (my-toc--definitions))
                     (lambda (a b) (< (nth 2 a) (nth 2 b)))))
        index section subsection)
    (dolist (item items)
      (let ((entry (if (eq (nth 0 item) 'definition)
                       (cons (nth 1 item) (nth 2 item))
                     (list (nth 1 item) (cons "." (nth 2 item))))))
        (cond
         ((eq (nth 0 item) 'section)
          (setq section entry subsection nil)
          (setq index (append index (list entry))))
         ((eq (nth 0 item) 'subsection)
          (setq subsection entry)
          (if section
              (nconc section (list entry))
            (setq index (append index (list entry)))))
         (subsection (nconc subsection (list entry)))
         (section (nconc section (list entry)))
         (t (setq index (append index (list entry)))))))
    index))

;; Use this index in the current buffer, e.g. from a major mode's hook
;; Python's flat index names methods Class.method, so they can be told apart from functions
(defun my-toc-use-sections-index ()
  "Nest the definitions in the current buffer's imenu index by section.
Each top-level definition goes in the section and subsection it
follows."
  (unless (eq imenu-create-index-function 'my-toc-imenu-index)
    (setq my-toc-definitions-function
          (if (derived-mode-p 'python-mode)
              'python-imenu-create-flat-index
            imenu-create-index-function))
    (set (make-local-variable 'imenu-create-index-function) 'my-toc-imenu-index)))

;; =========================================================
;; Table of contents buffer
;; =========================================================

;; Source buffer and window of a table of contents buffer
(defvar my-toc-source nil
  "Buffer whose table of contents the current buffer shows.")
(make-variable-buffer-local 'my-toc-source)
(defvar my-toc-source-window nil
  "Window showing the source buffer of the current table of contents.")
(make-variable-buffer-local 'my-toc-source-window)

;; Whether moving in a table of contents buffer shows each entry in the source window
(defvar my-toc-follow nil
  "Non-nil means moving in the table of contents shows each entry.
The entry is shown in its source window.")
(make-variable-buffer-local 'my-toc-follow)

;; Highlights use RefTeX's overlays: 2 for the current table of contents entry, 0 for the shown source
;; RefTeX also uses overlay 0 for its own brief highlights, so track whether the source highlight is ours
(defvar my-toc--source-highlighted nil
  "Non-nil means RefTeX's highlight overlay 0 marks a shown entry.
The entry was shown from a table of contents.")

;; Keys modeled on RefTeX's table of contents, listed in the header and in the mode's help (?)
(defvar my-toc-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "n") 'my-toc-next)
    (define-key map (kbd "p") 'my-toc-previous)
    (define-key map (kbd "SPC") 'my-toc-show-entry)
    (define-key map (kbd "TAB") 'my-toc-goto-entry)
    (define-key map (kbd "RET") 'my-toc-goto-entry-and-quit)
    (define-key map (kbd "q") 'my-toc-quit)
    (define-key map (kbd "r") 'revert-buffer)
    ;; Rescan with r only, not also g as in other special-mode buffers
    (define-key map (kbd "g") 'undefined)
    (define-key map (kbd "l") 'my-toc-toggle-definitions)
    (define-key map (kbd "f") 'my-toc-toggle-follow)
    (define-key map [mouse-2] 'my-toc-mouse-goto-entry-and-quit)
    map)
  "Keymap for `my-toc-mode'.")
(define-derived-mode my-toc-mode special-mode "TOC"
  "Major mode for a buffer's table of contents.
Each line is a section, subsection, or definition.

\\{my-toc-mode-map}"
  (set (make-local-variable 'revert-buffer-function)
       (lambda (&rest _) (my-toc--fill)))
  (add-hook 'post-command-hook 'my-toc--post-command nil t)
  ;; Keep point out of the header (cursor-intangible-mode was added in Emacs 25)
  (when (fboundp 'cursor-intangible-mode)
    (cursor-intangible-mode 1)))

;; Show or hide definitions with l, like RefTeX's labels
;; By default, hide them if there are headings to show instead, so a BibTeX file still shows its keys
(defvar my-toc-show-definitions 'unset
  "Whether the table of contents shows definitions.
If `unset', show them only if there are no headings.")
(make-variable-buffer-local 'my-toc-show-definitions)
(defvar my-toc--has-headings nil
  "Non-nil means the table of contents has headings.")
(make-variable-buffer-local 'my-toc--has-headings)
(defvar my-toc--has-definitions nil
  "Non-nil means the table of contents has definitions, shown or not.")
(make-variable-buffer-local 'my-toc--has-definitions)

;; Format entries like RefTeX's table of contents
;; A heading's line is a space, reftex-level-indent spaces per level (at the top, as many as a LaTeX \section), and a number
;; A definition's line is like a RefTeX label's: "> " and a fixed indentation of 7 levels, whatever its depth
;; Headings use RefTeX's section heading face for the whole line, and definitions its label face for the name
(defvar my-toc--number-leaves nil
  "Non-nil means entries without children are numbered headings.
Otherwise, entries without children are definitions.")
(make-variable-buffer-local 'my-toc--number-leaves)
(defun my-toc--index-has-headings (index)
  "Return non-nil if imenu INDEX has headings.
Headings are entries with children, or any entries if all entries
are headings."
  (let ((found (and index my-toc--number-leaves)))
    (dolist (entry index)
      (when (imenu--subalist-p entry)
        (setq found t)))
    found))
(defun my-toc--insert (index depth number-prefix)
  "Insert a line for each entry of imenu INDEX.
INDEX is DEPTH levels deep, and its headings are numbered after
NUMBER-PREFIX."
  (let ((count 0))
    (dolist (entry index)
      (unless (equal (car entry) ".")
        (let* ((children (and (imenu--subalist-p entry) (cdr entry)))
               (heading (or children my-toc--number-leaves))
               (number (when heading
                         (setq count (1+ count))
                         (concat number-prefix (number-to-string count))))
               (position (my-toc--position
                          (if children (cdr (assoc "." children)) (cdr entry))))
               (start (point)))
          (unless heading
            (setq my-toc--has-definitions t))
          (when (or heading my-toc-show-definitions)
            (if heading
                (let ((indent (make-string (* reftex-level-indent (+ depth 2)) ?\s)))
                  (insert (propertize (concat " " indent number " " (car entry) "\n")
                                      'face reftex-section-heading-face)))
              (insert "> " (make-string (* 7 reftex-level-indent) ?\s)
                      (propertize (car entry) 'face reftex-label-face)
                      "\n"))
            (put-text-property start (point) 'my-toc-entry t)
            (when (memq reftex-highlight-selection '(mouse both))
              (put-text-property start (1- (point)) 'mouse-face reftex-mouse-selected-face))
            (when position
              (put-text-property start (point) 'my-toc-marker
                                 (set-marker (make-marker) position my-toc-source))))
          (when children
            (my-toc--insert children (1+ depth) (concat (or number "") "."))))))))

;; Write RefTeX's three-line header, which point can't move into, then the entries
(defun my-toc--fill ()
  "Rebuild the current table of contents buffer from its source buffer.
Keep point on the same line."
  (let ((line (line-number-at-pos))
        (file (with-current-buffer my-toc-source
                (if buffer-file-name
                    (abbreviate-file-name buffer-file-name)
                  (buffer-name))))
        (index (with-current-buffer my-toc-source
                 (save-excursion (funcall imenu-create-index-function))))
        (inhibit-read-only t))
    (setq my-toc--number-leaves
          (with-current-buffer my-toc-source (derived-mode-p 'markdown-mode)))
    (setq my-toc--has-headings (my-toc--index-has-headings index))
    (setq my-toc--has-definitions nil)
    (when (eq my-toc-show-definitions 'unset)
      (setq my-toc-show-definitions (not my-toc--has-headings)))
    (erase-buffer)
    (insert "TABLE-OF-CONTENTS on " file "\n"
            "SPC=view TAB=goto RET=goto+hide [q]uit [r]escan [l]abels [f]ollow [?]Help\n"
            (make-string 78 ?-) "\n")
    (add-text-properties (point-min) (point)
                         (list 'face reftex-toc-header-face
                               'cursor-intangible t
                               'front-sticky '(cursor-intangible)
                               'rear-nonsticky '(cursor-intangible)))
    (my-toc--insert index 0 "")
    (goto-char (point-min))
    (forward-line (1- line))))

;; Move between entries with n and p, skipping the header
(defun my-toc--move (n)
  "Move forward N entries, or backward if N is negative.
Stop on the last entry reached."
  (let ((step (if (< n 0) -1 1))
        (count (abs n))
        (target (line-beginning-position)))
    (save-excursion
      (while (and (> count 0) (= (forward-line step) 0) (not (eobp)))
        (when (get-text-property (point) 'my-toc-entry)
          (setq target (point))
          (setq count (1- count)))))
    (goto-char target)))
(defun my-toc-next (&optional n)
  "Move to the next entry, or N entries forward."
  (interactive "p")
  (my-toc--move (or n 1)))
(defun my-toc-previous (&optional n)
  "Move to the previous entry, or N entries back."
  (interactive "p")
  (my-toc--move (- (or n 1))))

;; Highlight the current entry in the table of contents
(defun my-toc--highlight-entry ()
  "Highlight the current line of the table of contents if it's an entry."
  (if (get-text-property (line-beginning-position) 'my-toc-entry)
      (reftex-highlight 2 (line-beginning-position) (line-end-position))
    (reftex-unhighlight 2)))

;; Highlight a shown entry in the source buffer: a section or subsection's whole header, or else its line
(defun my-toc--highlight-source (marker)
  "Highlight the entry at MARKER in its buffer.
Replace any earlier highlight."
  (with-current-buffer (marker-buffer marker)
    (save-excursion
      (goto-char marker)
      (beginning-of-line)
      (let ((end (line-end-position)))
        (when comment-start
          (dolist (rule-char '("=" "-"))
            (when (looking-at (my-toc--header-regexp rule-char))
              (setq end (1- (match-end 0))))))
        (reftex-highlight 0 (point) end)
        (setq my-toc--source-highlighted t)))))
(defun my-toc--unhighlight-source ()
  "Remove the highlight of the entry last shown in its source buffer.
Leave RefTeX's own highlights alone."
  (when my-toc--source-highlighted
    (reftex-unhighlight 0)
    (setq my-toc--source-highlighted nil)))

;; Remove that highlight once a command ends outside the table of contents, however it was left
(defun my-toc--unhighlight-source-outside-toc ()
  "Remove the source highlight outside a table of contents.
Do nothing if the current buffer is a table of contents."
  (unless (eq major-mode 'my-toc-mode)
    (my-toc--unhighlight-source)))
(add-hook 'post-command-hook 'my-toc--unhighlight-source-outside-toc)

;; Follow mode (f): after each command, show and highlight the current line's entry in the source
(defun my-toc-toggle-follow ()
  "Turn follow mode on or off.
In follow mode, moving in the table of contents shows each entry
in its source window."
  (interactive)
  (setq my-toc-follow (not my-toc-follow))
  (unless my-toc-follow
    (my-toc--unhighlight-source))
  (message "Follow mode %s" (if my-toc-follow "on" "off")))
(defun my-toc--post-command ()
  "Highlight the current entry.
If follow mode is on, also show the entry in its source window."
  (my-toc--highlight-entry)
  (when (and my-toc-follow
             (get-text-property (line-beginning-position) 'my-toc-marker))
    (my-toc-show-entry)))

;; Show the current buffer's table of contents in a window on the left, starting at point's entry
(defun my-toc ()
  "Show a table of contents of the current buffer on the left.
It lists the buffer's sections, subsections, and definitions."
  (interactive)
  (let* ((source (current-buffer))
         (here (point))
         (toc (get-buffer-create (format "*TOC: %s*" (buffer-name))))
         (toc-window (get-buffer-window toc)))
    (if toc-window
        (select-window toc-window)
      (let ((source-window (split-window-horizontally)))
        (switch-to-buffer toc)
        (with-current-buffer toc
          (unless (eq major-mode 'my-toc-mode)
            (my-toc-mode))
          (setq my-toc-source source)
          (setq my-toc-source-window source-window))))
    (goto-char (point-min))
    (my-toc--fill)
    (my-toc--goto-position here)
    (my-toc--highlight-entry)))
(defun my-toc--goto-position (position)
  "Move to the last entry at or before POSITION in the source buffer.
If there is no such entry, move to the first entry."
  (goto-char (point-min))
  (my-toc--move 1)
  (let ((line (point)))
    (while (not (eobp))
      (let ((marker (get-text-property (point) 'my-toc-marker)))
        (when (and marker (<= marker position))
          (setq line (point))))
      (forward-line 1))
    (goto-char line)))

;; Show or hide the definitions with l, staying on the same heading
(defun my-toc-toggle-definitions ()
  "Show or hide the definitions under the headings.
Stay on the current entry, or on its heading if it is hidden."
  (interactive)
  (let ((marker (get-text-property (line-beginning-position) 'my-toc-marker)))
    (cond
     ((not my-toc--has-headings)
      (message "No headings to show without the definitions"))
     ((not my-toc--has-definitions)
      (message "No definitions to show or hide"))
     (t
      (setq my-toc-show-definitions (not my-toc-show-definitions))
      (my-toc--fill)
      (my-toc--goto-position (if marker (marker-position marker) 1))
      (my-toc--highlight-entry)
      (message "Definitions %s" (if my-toc-show-definitions "shown" "hidden"))))))

;; Show or jump to the entry on the current line
(defun my-toc--entry-window ()
  "Show the entry on the current line in its source window.
Return that window."
  (let ((marker (get-text-property (line-beginning-position) 'my-toc-marker))
        (window my-toc-source-window))
    (unless marker
      (user-error "This entry has no position"))
    (unless (and (window-live-p window) (eq (window-buffer window) my-toc-source))
      (setq window (display-buffer my-toc-source)))
    (with-selected-window window
      (goto-char marker)
      (recenter 0))
    window))
(defun my-toc-show-entry ()
  "Show and highlight the entry on the current line in its source window.
Stay in the table of contents."
  (interactive)
  (my-toc--entry-window)
  (my-toc--highlight-source (get-text-property (line-beginning-position) 'my-toc-marker)))
(defun my-toc-goto-entry ()
  "Jump to the entry on the current line, keeping the table of contents open."
  (interactive)
  (select-window (my-toc--entry-window)))
(defun my-toc-goto-entry-and-quit ()
  "Jump to the entry on the current line and close the table of contents."
  (interactive)
  (let ((toc-window (selected-window)))
    (my-toc-goto-entry)
    (my-toc--delete toc-window)))
(defun my-toc-mouse-goto-entry-and-quit (event)
  "Jump to the entry clicked in mouse EVENT and close the table of contents."
  (interactive "e")
  (mouse-set-point event)
  (my-toc-goto-entry-and-quit))
(defun my-toc-quit ()
  "Close the table of contents and return to its source window."
  (interactive)
  (let ((toc-window (selected-window)))
    (when (window-live-p my-toc-source-window)
      (select-window my-toc-source-window))
    (my-toc--delete toc-window)))
(defun my-toc--delete (toc-window)
  "Delete TOC-WINDOW, or bury its buffer if it's the only window."
  (if (one-window-p t)
      (with-selected-window toc-window (bury-buffer))
    (delete-window toc-window)))

(provide 'my-toc)

;;; my-toc.el ends here
