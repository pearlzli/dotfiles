;;; -*- lexical-binding: t; -*-

;; Define with-eval-after-load for Emacs versions < 24.4)
(unless (fboundp 'with-eval-after-load)
  (defmacro with-eval-after-load (file &rest body)
    `(eval-after-load ,file '(progn ,@body))))

;; =========================================================
;; CSV
;; =========================================================

;; Automatically go into align mode
(add-hook 'csv-mode-hook 'csv-align-mode)

;; =========================================================
;; Diffing and merging
;; =========================================================

;; ---------------------------------------------------------
;; Diff mode
;; ---------------------------------------------------------

;; Don't highlight trailing whitespace in diff buffers
(add-hook 'diff-mode-hook (lambda () (setq show-trailing-whitespace nil)))

;; Colors for headers, context lines, and added, changed, and removed lines
(with-eval-after-load 'diff-mode
  (set-face-foreground 'diff-header "black")
  (set-face-foreground 'diff-context "brightblack")
  (set-face-attribute 'diff-added nil :background "green" :foreground "black")
  (set-face-attribute 'diff-changed nil :background "yellow" :foreground "black")
  (set-face-attribute 'diff-removed nil :background "brightred" :foreground "black")
  (set-face-attribute 'diff-refine-added nil :inherit 'diff-added)
  (set-face-attribute 'diff-refine-changed nil :inherit 'diff-changed)
  (set-face-attribute 'diff-refine-removed nil :inherit 'diff-removed))

;; ---------------------------------------------------------
;; SMerge mode
;; ---------------------------------------------------------

;; Show conflict markers in gray, and each side of a conflict in the diff-mode colors
(with-eval-after-load 'smerge-mode
  (set-face-background 'smerge-markers "brightblack")
  (set-face-attribute 'smerge-lower nil :inherit 'diff-added :background nil)
  (set-face-attribute 'smerge-upper nil :inherit 'diff-removed :background nil)
  (set-face-attribute 'smerge-refined-added nil :inherit 'diff-added :background nil)
  (set-face-attribute 'smerge-refined-changed nil :inherit 'diff-changed :background nil)
  (set-face-attribute 'smerge-refined-removed nil :inherit 'diff-removed :background nil))

;; ---------------------------------------------------------
;; Ediff (interactive diffing and merging)
;; ---------------------------------------------------------

;; Use black text in highlighted differences
(with-eval-after-load 'ediff
  (set-face-foreground 'ediff-current-diff-Ancestor "black")
  (set-face-foreground 'ediff-current-diff-A "black")
  (set-face-foreground 'ediff-current-diff-B "black")
  (set-face-foreground 'ediff-current-diff-C "black")
  (set-face-foreground 'ediff-even-diff-Ancestor "black")
  (set-face-foreground 'ediff-even-diff-A "black")
  (set-face-foreground 'ediff-even-diff-B "black")
  (set-face-foreground 'ediff-even-diff-C "black")
  (set-face-foreground 'ediff-fine-diff-Ancestor "black")
  (set-face-foreground 'ediff-fine-diff-A "black")
  (set-face-foreground 'ediff-fine-diff-B "black")
  (set-face-foreground 'ediff-fine-diff-C "black")
  (set-face-foreground 'ediff-odd-diff-Ancestor "black")
  (set-face-foreground 'ediff-odd-diff-A "black")
  (set-face-foreground 'ediff-odd-diff-B "black")
  (set-face-foreground 'ediff-odd-diff-C "black"))

;; Show the compared buffers side by side
(with-eval-after-load 'ediff
  (setq ediff-split-window-function 'split-window-horizontally))

;; Revert the compared buffers and recompute the differences with C-x C-r (or M-x revert-buffer)
;; ediff-mode-map is rebuilt for each session, so set this from the setup hook
(with-eval-after-load 'ediff
  (add-hook 'ediff-keymap-setup-hook
            (lambda ()
              (setq-local revert-buffer-function
                          (lambda (&rest _) (ediff-revert-buffers-then-recompute-diffs t))))))

(defun my-ediff--control-buffer ()
  "Return the Ediff control buffer for the current buffer.
Signal a `user-error' if there is no Ediff session."
  (let ((control-buffer
         (cond ((eq major-mode 'ediff-mode) (current-buffer))
               ;; A compared buffer lists the control buffers of its Ediff sessions
               ((bound-and-true-p ediff-this-buffer-ediff-sessions)
                (car ediff-this-buffer-ediff-sessions))
               (t (get-buffer "*Ediff Control Panel*")))))
    (unless (buffer-live-p control-buffer)
      (user-error "No Ediff session"))
    control-buffer))

(defun my-ediff--highlighting-on-p ()
  "Return non-nil if all differences are highlighted with faces.
Call this in an Ediff control buffer."
  (and ediff-use-faces ediff-highlight-all-diffs))

(defun my-ediff--cycle-highlighting (done-p)
  "Cycle the Ediff highlighting until DONE-P returns non-nil.
Call this in an Ediff control buffer.  DONE-P is a function of no
arguments, called in that buffer."
  ;; Hide the message from each step of the cycle
  (let ((inhibit-message t)
        (steps 0))
    ;; ediff-toggle-hilit cycles through all differences, the current difference, ASCII flags, and off
    ;; Stop after one full cycle in case DONE-P is never satisfied, e.g. without face support
    (while (and (not (funcall done-p)) (< steps 4))
      (ediff-toggle-hilit)
      (setq steps (1+ steps)))))

;; Restore the Ediff window layout and highlighting from any buffer with C-c r
(defun my-ediff-restore ()
  "Switch to the Ediff control panel and restore the Ediff display.
Restore the Ediff window layout, and highlight all differences."
  (interactive)
  (switch-to-buffer (my-ediff--control-buffer))
  (my-ediff--cycle-highlighting #'my-ediff--highlighting-on-p)
  (ediff-recenter))
(bind-key "C-c r" 'my-ediff-restore)

;; Turn highlighting of the differences off or on from any buffer with C-c h
(defun my-ediff-toggle-highlighting ()
  "Toggle highlighting of the differences in the current Ediff session.
Turn highlighting off, or back on if it is already off, without
changing the window layout."
  (interactive)
  (with-current-buffer (my-ediff--control-buffer)
    ;; ediff-toggle-hilit recenters, which restores the Ediff window layout
    (save-window-excursion
      (if (eq ediff-highlighting-style 'off)
          (my-ediff--cycle-highlighting #'my-ediff--highlighting-on-p)
        (my-ediff--cycle-highlighting (lambda () (eq ediff-highlighting-style 'off)))))
    (message "Ediff highlighting %s" (if (eq ediff-highlighting-style 'off) "off" "on"))))
(bind-key "C-c h" 'my-ediff-toggle-highlighting)

;; =========================================================
;; Emacs Lisp
;; =========================================================

;; Show a table of contents of sections, subsections, and definitions with C-c t
(define-key emacs-lisp-mode-map (kbd "C-c t") 'my-toc)

;; =========================================================
;; HTML
;; =========================================================

;; Edit Liquid templates in html-mode
(add-to-list 'auto-mode-alist '("\\.liquid\\'" . html-mode))

;; =========================================================
;; Julia
;; =========================================================

;; Show a table of contents of sections, subsections, and definitions with C-c t
(with-eval-after-load 'julia-mode
  (define-key julia-mode-map (kbd "C-c t") 'my-toc))

;; Replace a LaTeX name before point, such as \pi, with its Unicode character with TAB
(with-eval-after-load 'julia-mode
  (define-key julia-mode-map (kbd "TAB") 'julia-latexsub-or-indent))

;; =========================================================
;; LaTeX
;; =========================================================

;; ---------------------------------------------------------
;; Parsing and style files
;; ---------------------------------------------------------

;; Parse documents on load and save
;; https://emacs.stackexchange.com/a/13870/14500
(setq TeX-parse-self t)
(setq TeX-auto-save t)

;; Keep the parsed style files for my classes and packages in tex/latex/auto
(setq TeX-auto-private '("~/dotfiles/tex/latex/auto"))
(setq TeX-style-private '("~/dotfiles/tex/latex/auto"))

;; Regenerate those style files with the Auto Generate command (C-c C-c)
;; https://tex.stackexchange.com/a/410552/116532
;; https://www.gnu.org/software/auctex/manual/auctex/Parsing-Files.html
(defun my-TeX-auto-generate ()
  "Auto-generate style hooks and reapply them."
  (TeX-auto-generate "~/dotfiles/tex/latex" "~/dotfiles/tex/latex/auto")
  (TeX-normal-mode))
(with-eval-after-load 'tex
  (add-to-list 'TeX-command-list
               '("Auto Generate" "my-TeX-auto-generate" TeX-run-function nil t
                 :help "Auto generate and reapply style hooks")
               t))

;; ---------------------------------------------------------
;; Editing
;; ---------------------------------------------------------

;; Add custom font specifier commands
;; https://tex.stackexchange.com/a/239547
(with-eval-after-load 'latex
  (add-to-list 'LaTeX-font-list '(?\C-l "\\lstinline{" "}")))

;; Don't line up & in align environments
(with-eval-after-load 'latex
  (dolist (env '("align" "align*"))
    (let ((entry (assoc env LaTeX-indent-environment-list)))
      (when entry
        (setcdr entry nil)))))

;; Don't ask for a label when inserting a section
(with-eval-after-load 'latex
  (setq LaTeX-section-hook (delq 'LaTeX-section-label LaTeX-section-hook)))

;; Insert braces after \bracket, \curly, and \paren but not after the other macros listed
(setq TeX-insert-braces-alist
      '(("bracket" . t)
        ("centering")
        ("clearpage")
        ("curly" . t)
        ("maketitle")
        ("noindent")
        ("pagebreak")
        ("paren" . t)
        ("titlepage")))

;; Insert dates as Month D, YYYY
;; https://emacs.stackexchange.com/a/13046/14500
(setq TeX-date-format "%B %-d, %Y")

;; ---------------------------------------------------------
;; Display
;; ---------------------------------------------------------

;; Set font colors
(with-eval-after-load 'font-latex
  (set-face-attribute 'font-latex-sectioning-5-face nil :foreground "magenta" :weight 'bold)
  (set-face-foreground 'font-latex-bold-face "brightred")
  (set-face-foreground 'font-latex-italic-face "brightred")
  (set-face-foreground 'font-latex-math-face "brightyellow"))

;; Define custom keywords to be syntax highlighted
;; https://www.gnu.org/software/auctex/manual/auctex/Fontification-of-macros.html
(setq font-latex-match-reference-keywords '(("numinput" "[{")))
(setq font-latex-match-textual-keywords '(("floatnote" "{")))
(setq font-latex-match-warning-keywords '(("todo" "{")))

;; ---------------------------------------------------------
;; Viewing PDFs
;; ---------------------------------------------------------

;; Open the PDF in Skim with the View command (C-c C-c)
(with-eval-after-load 'tex
  (setcar (cdr (assoc "View" TeX-command-list)) "open -a Skim %s.pdf"))

;; ---------------------------------------------------------
;; Beamer
;; ---------------------------------------------------------

;; Don't ask for an overlay specification when inserting an \item
;; https://emacs.stackexchange.com/a/7573/14500
(setq LaTeX-beamer-item-overlay-flag nil)

;; Treat beamer wideitemize/wideenumerate environments like itemize/enumerate
(defun my-LaTeX-add-wide-lists ()
  "Treat the wideitemize and wideenumerate environments as lists.
In beamer documents that define them, make `C-c C-e' start the
environment with an `\\item', and make `M-RET' in it insert an
`\\item' with beamer's overlay prompt."
  (when (eq (cdr (assoc "itemize" LaTeX-item-list)) 'LaTeX-item-beamer)
    (dolist (env '("wideitemize" "wideenumerate"))
      (when (assoc env (LaTeX-environment-list))
        (LaTeX-add-environments (list env 'LaTeX-env-item))
        (add-to-list 'LaTeX-item-list (cons env 'LaTeX-item-beamer))))))
(add-hook 'TeX-update-style-hook #'my-LaTeX-add-wide-lists)

;; ---------------------------------------------------------
;; RefTeX
;; ---------------------------------------------------------

;; Use more intuitive key bindings
;; Must be set before loading RefTeX
(setq reftex-extra-bindings t)

;; Load RefTeX, turn on in LaTeX buffers, integrate with AUCTeX
(require 'reftex)
(add-hook 'LaTeX-mode-hook 'turn-on-reftex)
(setq reftex-plug-into-AUCTeX t)

;; Set the default bibliography file
;; https://tex.stackexchange.com/a/54825/116532
(setq reftex-default-bibliography '("~/Drive/econ/literature/zotero_library.bib"))

;; Show the table of contents in a window beside the document, half the frame wide
;; https://www.reddit.com/r/emacs/comments/bdwqwy/get_reftexs_toc_to_open_to_the_left_of_the_tex/el5qfw1/
(setq reftex-toc-split-windows-horizontally t)
(setq reftex-toc-split-windows-fraction 0.5)

;; Show beamer frame titles in the table of contents
;; https://tex.stackexchange.com/a/561161
(setq reftex-section-levels
      '(("part" . 0)
        ("chapter" . 1)
        ("section" . 2)
        ("subsection" . 3)
        ("subsubsection" . 4)
        ("paragraph" . 5)
        ("subparagraph" . 6)
        ("frametitle" . -5))) ; negative level is unnumbered version of positive value

;; Label prefixes for theorem-like environments, with type key T
(setq reftex-label-alist
      '(("assump" ?T "assump:" nil nil nil -3)
        ("claim" ?T "claim:" nil nil nil -3)
        ("conj" ?T "conj:" nil nil nil -3)
        ("corollary" ?T "cor:" nil nil nil -3)
        ("defn" ?T "defn:" nil nil nil -3)
        ("lemma" ?T "lemma:" nil nil nil -3)
        ("prop" ?T "prop:" nil nil nil -3)
        ("theorem" ?T "theorem:" nil nil nil -3)
        ("remark" ?T "remark:" nil nil nil -3)))

;; Reference macros offered when inserting a reference, with the key that selects each
(setq reftex-ref-style-alist
      '(("Default" t
         (("\\ref" ?\C-m)
          ("\\pageref" ?p)
          ("\\eqref" ?e)))
        ("Cleveref" "cleveref"
         (("\\cref" ?c)
          ("\\Cref" ?C)
          ("\\cpageref" ?d)
          ("\\Cpageref" ?D)))))
(setq reftex-ref-style-default-list '("Default" "Cleveref"))

;; ---------------------------------------------------------
;; BibTeX
;; ---------------------------------------------------------

;; Show a table of contents of citation keys with C-c t
(with-eval-after-load 'bibtex
  (define-key bibtex-mode-map (kbd "C-c t") 'my-toc))

;; =========================================================
;; Markdown
;; =========================================================

;; ---------------------------------------------------------
;; Editing
;; ---------------------------------------------------------

;; Use header characters only on the left
(setq markdown-asymmetric-header t)

;; Indent list items by 2 spaces
(setq markdown-list-indent-width 2)

;; Wrap the region or the word at point in <mark> and </mark>
;; If point is already in highlighted text, remove the tags instead
(defconst markdown-regex-highlight
  "\\(?1:^\\|[^\\]\\)\\(?2:\\(?3:<mark>\\)\\(?4:[^ \n\t\\]\\|[^ \n\t]\\(?:.\\|\n[^\n]\\)*?[^\\ ]\\)\\(?5:</mark>\\)\\)"
  "Regular expression for matching highlighted text, <mark>...</mark>.

- Group 1 matches the character before the opening <mark>, if
  any, ensuring that it is not a backslash escape.
- Group 2 matches the entire expression, including delimiters.
- Groups 3 and 5 match the opening and closing delimiters.
- Group 4 matches the text inside the delimiters.")
(defun markdown-insert-highlight ()
  (interactive)
  (markdown--insert-common
   "<mark>" "</mark>" markdown-regex-highlight 2 4 'markdown-highlight-face))

;; Wrap the region or the word at point in $ signs
;; If point is already in inline math, remove the $ signs instead
(defconst markdown-regex-math-inline
  "\\(?1:^\\|[^\\]\\)\\(?2:\\(?3:\\$\\)\\(?4:[^ \n\t\\]\\|[^ \n\t]\\(?:.\\|\n[^\n]\\)*?[^\\ ]\\)\\(?5:\\$\\)\\)"
  "Regular expression for matching inline math, $...$.

- Group 1 matches the character before the opening $, if any,
  ensuring that it is not a backslash escape.
- Group 2 matches the entire expression, including delimiters.
- Groups 3 and 5 match the opening and closing delimiters.
- Group 4 matches the text inside the delimiters.")
(defun markdown-insert-math-inline ()
  (interactive)
  (markdown--insert-common
   "\$" "\$" markdown-regex-math-inline 2 4 'markdown-math-face))

;; Use C-c C-f as the prefix for inserting markup, as in AUCTeX
(with-eval-after-load 'markdown-mode
  (define-key markdown-mode-map (kbd "C-c C-f")
    (lookup-key markdown-mode-map (kbd "C-c C-s")))
  (define-key markdown-mode-map (kbd "C-c C-s") nil)
  (define-key markdown-mode-style-map (kbd "C-b") 'markdown-insert-bold)
  (define-key markdown-mode-style-map (kbd "C-c") 'markdown-insert-code)
  (define-key markdown-mode-style-map (kbd "C-e") 'markdown-insert-italic)
  (define-key markdown-mode-style-map (kbd "C-i") 'markdown-insert-italic)
  (define-key markdown-mode-style-map (kbd "C-m") 'markdown-insert-highlight)
  (define-key markdown-mode-style-map (kbd "C-s") 'markdown-insert-strike-through)
  (define-key markdown-mode-style-map (kbd "b") nil)
  (define-key markdown-mode-style-map (kbd "c") nil)
  (define-key markdown-mode-style-map (kbd "e") nil)
  (define-key markdown-mode-style-map (kbd "i") nil)
  (define-key markdown-mode-style-map (kbd "m") 'markdown-insert-math-inline)
  (define-key markdown-mode-style-map (kbd "s") nil))

;; ---------------------------------------------------------
;; Display
;; ---------------------------------------------------------

;; Hide link URLs
(setq markdown-hide-urls t)

;; Syntax highlight math
(setq markdown-enable-math t)

;; Syntax highlighting inside code blocks
(setq markdown-fontify-code-blocks-natively t)

;; Lighter gray background for code blocks, extended to the window edge
(with-eval-after-load 'markdown-mode
  (set-face-attribute 'markdown-code-face nil :background "#3a3a3a" :extend t)
  (set-face-attribute 'markdown-pre-face nil :background "#3a3a3a" :extend t))

;; ---------------------------------------------------------
;; Navigation
;; ---------------------------------------------------------

;; Show a table of contents of headings with C-c t
(with-eval-after-load 'markdown-mode
  (define-key markdown-mode-map (kbd "C-c t") 'my-toc))

;; C-c C-f now inserts markup, so free C-c C-b as well
;; Move between headings at the same level with C-c C-n and C-c C-p instead
(with-eval-after-load 'markdown-mode
  (define-key markdown-mode-map (kbd "C-c C-b") nil)
  (define-key markdown-mode-map (kbd "C-c C-p") 'markdown-outline-previous-same-level)
  (define-key markdown-mode-map (kbd "C-c C-n") 'markdown-outline-next-same-level))

;; =========================================================
;; Pandoc
;; =========================================================

;; Turn on pandoc-mode in Markdown buffers
(add-hook 'markdown-mode-hook 'pandoc-mode)

;; Notes on pandoc-{revert,load-default}-settings:
;; - In theory, load-default should look for local settings first, then global settings
;; - In practice, only global settings are read, so need to call revert
;; - Must add hooks in (revert, load-default) order so that they're run in (load-default, revert) order
(setq pandoc-data-dir "~/dotfiles/pandoc/pandoc-mode")
(setq pandoc-pdf-viewer "skim")
(add-hook 'pandoc-mode-hook 'pandoc-revert-settings)
(add-hook 'pandoc-mode-hook 'pandoc-load-default-settings)

;; Use AUCTeX-like key bindings
(with-eval-after-load 'pandoc-mode
  (define-key pandoc-mode-map (kbd "C-c C-c") 'pandoc-run-pandoc)
  (define-key pandoc-mode-map (kbd "C-c C-v") 'pandoc-view-output))

;; =========================================================
;; Python
;; =========================================================

;; Don't warn when the indentation offset can't be guessed
;; https://stackoverflow.com/a/51966682/2756250
(setq python-indent-guess-indent-offset-verbose nil)

;; Show a table of contents of sections, subsections, and definitions with C-c t
(with-eval-after-load 'python
  (define-key python-mode-map (kbd "C-c t") 'my-toc))

;; Add Julia-like tab-Unicode substitution
(defun my-latexsub-or-indent ()
  "Replace the LaTeX name before point with its Unicode character.
Look up the name, such as `\\pi', in `julia-mode-latexsubs'.  If
there is no such name before point, indent the line instead."
  (interactive "*")
  (let* ((end (point))
         (beg (save-excursion
                (skip-chars-backward "^\\\\ \t\n")
                (and (eq (char-before) ?\\) (1- (point)))))
         (name (and beg (buffer-substring-no-properties beg end)))
         (sub (and name (gethash name julia-mode-latexsubs))))
    (if sub
        (progn
          (delete-region beg end)
          (insert sub))
      (indent-for-tab-command))))
(with-eval-after-load 'python
  (require 'julia-mode)
  (define-key python-mode-map (kbd "TAB") 'my-latexsub-or-indent))

;; =========================================================
;; Stata
;; =========================================================

;; Load ado-mode
(add-to-list 'load-path "~/.emacs.d/ado-mode/lisp")
(autoload 'ado-mode "ado-mode" "Stata mode (ado-mode)" t)
(setq auto-mode-alist (cons '("\\.do$" . ado-mode) auto-mode-alist))

;; Indent by 4 spaces, with closing braces at the same level as opening braces
;; Indent the region rather than just the current line with TAB
(setq ado-tab-width 4)
(setq ado-close-under-line-flag nil)
(with-eval-after-load 'ado-mode
  (define-key ado-mode-map (kbd "TAB") 'ado-indent-region))

;; Send the current command to Stata with C-c C-c, and the whole buffer with C-c C-a
;; Sending requires xclip-mode, so warn if it's off
(with-eval-after-load 'ado-mode
  (define-key ado-mode-map (kbd "C-c C-c") 'ado-send-command-to-stata)
  (define-key ado-mode-map (kbd "C-c C-a") 'ado-send-buffer-to-stata)
  (unless (bound-and-true-p xclip-mode)
    (display-warning 'initialization "xclip-mode not active; can't use ado-send-{command,buffer}-to-stata")))

;; =========================================================
;; Table of contents
;; =========================================================

;; Load the table of contents library (my-toc.el) when first used
(autoload 'my-toc "my-toc" "Show a table of contents of the current buffer." t)
(autoload 'my-toc-use-sections-index "my-toc")

;; Nest definitions in sections and subsections in these modes' imenu indexes
(dolist (hook '(julia-mode-hook python-mode-hook emacs-lisp-mode-hook))
  (add-hook hook 'my-toc-use-sections-index))
