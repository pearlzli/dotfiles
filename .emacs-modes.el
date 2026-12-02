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

;; Diff mode
(with-eval-after-load 'diff-mode
  (set-face-background 'trailing-whitespace nil)
  (set-face-foreground 'diff-header "black")
  (set-face-foreground 'diff-context "brightblack")
  (set-face-attribute 'diff-added nil :background "green" :foreground "black")
  (set-face-attribute 'diff-changed nil :background "yellow" :foreground "black")
  (set-face-attribute 'diff-removed nil :background "brightred" :foreground "black")
  (set-face-attribute 'diff-refine-added nil :inherit 'diff-added)
  (set-face-attribute 'diff-refine-changed nil :inherit 'diff-changed)
  (set-face-attribute 'diff-refine-removed nil :inherit 'diff-removed))

;; SMerge mode
(with-eval-after-load 'smerge-mode
  (set-face-background 'smerge-markers "brightblack")
  (set-face-attribute 'smerge-lower nil :inherit 'diff-added :background nil)
  (set-face-attribute 'smerge-upper nil :inherit 'diff-removed :background nil)
  (set-face-attribute 'smerge-refined-added nil :inherit 'diff-added :background nil)
  (set-face-attribute 'smerge-refined-changed nil :inherit 'diff-changed :background nil)
  (set-face-attribute 'smerge-refined-removed nil :inherit 'diff-removed) :background nil)

;; Ediff (interactive diffing and merging)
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
  (set-face-foreground 'ediff-odd-diff-C "black")
  (setq ediff-split-window-function 'split-window-horizontally)
  ;; ediff-mode-map is rebuilt for each session, so bind keys from this hook
  (add-hook 'ediff-keymap-setup-hook
            (lambda ()
              (define-key ediff-mode-map (kbd "M-r")
                (lambda () (interactive) (ediff-revert-buffers-then-recompute-diffs t))))))

;; =========================================================
;; HTML
;; =========================================================

(add-to-list 'auto-mode-alist '("\\.liquid\\'" . html-mode))

;; =========================================================
;; Julia
;; =========================================================

(defun julia-occur-functions () ; https://stackoverflow.com/a/24994254/2756250
  "Show a table of contents of function definitions for the current document."
  (interactive) (occur "^function") (other-window 1))
(with-eval-after-load 'julia-mode
  (define-key julia-mode-map (kbd "TAB") 'julia-latexsub-or-indent)
  (define-key julia-mode-map (kbd "C-c t") 'julia-occur-functions))

;; =========================================================
;; LaTeX
;; =========================================================

; AUCTeX parsing .tex to .el
(setq TeX-parse-self t) ; make AUCTeX run bibtex
(setq TeX-auto-save t)  ; https://emacs.stackexchange.com/a/13870/14500
(setq TeX-auto-private '("~/dotfiles/tex/latex/auto"))
(setq TeX-style-private '("~/dotfiles/tex/latex/auto"))
(defun my-TeX-auto-generate ()
  "Auto-generate and reapply style hooks"
  (TeX-auto-generate "~/dotfiles/tex/latex" "~/dotfiles/tex/latex/auto") ; https://tex.stackexchange.com/a/410552/116532
  'TeX-normal-mode) ; https://www.gnu.org/software/auctex/manual/auctex/Parsing-Files.html

; Treat beamer wideitemize/wideenumerate environments like itemize/enumerate
(defun my-LaTeX-add-wide-lists ()
  "In beamer documents that define wideitemize or wideenumerate, make `C-c C-e' start the environment with an `\\item', and make `M-RET' in it insert an `\\item' with beamer's overlay prompt."
  ;; AUCTeX's beamer style sets itemize's item command to LaTeX-item-beamer
  (when (eq (cdr (assoc "itemize" LaTeX-item-list)) 'LaTeX-item-beamer)
    (dolist (env '("wideitemize" "wideenumerate"))
      ;; Skip environments that the document's classes, packages, and source don't define
      (when (assoc env (LaTeX-environment-list))
        (LaTeX-add-environments (list env 'LaTeX-env-item))
        (add-to-list 'LaTeX-item-list (cons env 'LaTeX-item-beamer))))))
(add-hook 'TeX-update-style-hook #'my-LaTeX-add-wide-lists)

; Add custom font specifier commands
; https://tex.stackexchange.com/a/239547
(with-eval-after-load 'latex
  (add-to-list 'LaTeX-font-list '(?\C-l "\\lstinline{" "}")))

; Set font colors
(with-eval-after-load 'font-latex
  (set-face-attribute 'font-latex-sectioning-5-face nil :foreground "magenta" :weight 'bold)
  (set-face-foreground 'font-latex-bold-face "brightred")
  (set-face-foreground 'font-latex-italic-face "brightred")
  (set-face-foreground 'font-latex-math-face "brightyellow"))

; RefTeX
(setq reftex-extra-bindings t) ; use more intuitive key bindings (must be defined before loading RefTeX)
(require 'reftex)
(add-hook 'LaTeX-mode-hook 'turn-on-reftex)
(setq reftex-default-bibliography '("~/Drive/econ/literature/zotero_library.bib")) ; set default bib file (https://tex.stackexchange.com/a/54825/116532)
(setq reftex-plug-into-AUCTeX t)
(setq reftex-toc-split-windows-horizontally t) ; split window horizontally to show toc (https://www.reddit.com/r/emacs/comments/bdwqwy/get_reftexs_toc_to_open_to_the_left_of_the_tex/el5qfw1/)
(setq reftex-toc-split-windows-fraction 0.5) ; set toc width
(setq reftex-section-levels ; show beamer frametitles in toc (https://tex.stackexchange.com/a/561161)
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
      '(("Default" t (("\\ref" ?\C-m) ("\\pageref" ?p) ("\\eqref" ?e)))
        ("Cleveref" "cleveref"
         (("\\cref" ?c) ("\\Cref" ?C) ("\\cpageref" ?d) ("\\Cpageref" ?D)))))
(setq reftex-ref-style-default-list '("Default" "Cleveref"))

; BibTeX
(defun bibtex-occur-citation-keys () ; https://stackoverflow.com/a/24994254/2756250
  "Show a table of contents of citation keys for the current document."
  (interactive) (occur "^@") (other-window 1))
(with-eval-after-load 'bibtex
  (define-key bibtex-mode-map (kbd "C-c t") 'bibtex-occur-citation-keys))

; Beamer
(setq LaTeX-beamer-item-overlay-flag nil) ; don't ask for itemize overlay in Beamer (https://emacs.stackexchange.com/a/7573/14500)
(defun LaTeX-beamer-replace-frametitle ()
  "Replace \\begin{frame}{My Title} with \\begin{frame}\\n\\frametitle{My Title}"
  (interactive)
  (replace-regexp "\\\\begin{frame}\\(<.*>\\)?\\(\\[.*\\]\\)?{" "\\\\begin{frame}\\1\\2
  \\\\frametitle{"))

; Define custom keywords to be syntax highlighted
; https://www.gnu.org/software/auctex/manual/auctex/Fontification-of-macros.html
(setq font-latex-match-reference-keywords '(("numinput" "[{")))
(setq font-latex-match-textual-keywords '(("floatnote" "{")))
(setq font-latex-match-warning-keywords '(("todo" "{")))

; TeX commands (C-c C-c)
(with-eval-after-load 'tex
  ;; Open the PDF in Skim
  (setcar (cdr (assoc "View" TeX-command-list)) "open -a Skim %s.pdf")
  ;; Regenerate the parsed style files for my classes and packages
  (add-to-list 'TeX-command-list
               '("Auto Generate" "my-TeX-auto-generate" TeX-run-function nil t
                 :help "Auto generate and reapply style hooks")
               t))

; Insertion and indentation
(with-eval-after-load 'latex
  ;; Don't line up & in align environments
  (dolist (env '("align" "align*"))
    (let ((entry (assoc env LaTeX-indent-environment-list)))
      (when entry
        (setcdr entry nil))))
  ;; Don't ask for a label when inserting a section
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

; Misc
(setq TeX-date-format "%B %-d, %Y") ; Month D, YYYY (https://emacs.stackexchange.com/a/13046/14500)
(with-eval-after-load 'warnings
  (add-to-list 'warning-suppress-types '(auctex)))

;; =========================================================
;; Markdown
;; =========================================================

(setq markdown-asymmetric-header t)
(setq markdown-enable-math t)
(setq markdown-hide-urls t)
(setq markdown-fontify-code-blocks-natively t)
(setq markdown-list-indent-width 2)
(add-hook 'markdown-mode-hook 'pandoc-mode)
(defconst markdown-regex-highlight
  "\\(?1:^\\|[^\\]\\)\\(?2:\\(?3:<mark>\\)\\(?4:[^ \n\t\\]\\|[^ \n\t]\\(?:.\\|\n[^\n]\\)*?[^\\ ]\\)\\(?5:</mark>\\)\\)"
  "Regular expression for matching highlighted (marked) text.
Group 1 matches the character before the opening tilde, if any,
ensuring that it is not a backslash escape.
Group 2 matches the entire expression, including delimiters.
Groups 3 and 5 matches the opening and closing delimiters.
Group 4 matches the text inside the delimiters.")
(defun markdown-insert-highlight ()
  (interactive)
  (markdown--insert-common
   "<mark>" "</mark>" markdown-regex-highlight 2 4 'markdown-highlight-face))
(defconst markdown-regex-math-inline
  "\\(?1:^\\|[^\\]\\)\\(?2:\\(?3:\\$\\)\\(?4:[^ \n\t\\]\\|[^ \n\t]\\(?:.\\|\n[^\n]\\)*?[^\\ ]\\)\\(?5:\\$\\)\\)"
  "Regular expression for matching math mode text.
Group 1 matches the character before the opening tilde, if any,
ensuring that it is not a backslash escape.
Group 2 matches the entire expression, including delimiters.
Groups 3 and 5 matches the opening and closing delimiters.
Group 4 matches the text inside the delimiters.")
(defun markdown-insert-math-inline ()
  (interactive)
  (markdown--insert-common
   "\$" "\$" markdown-regex-math-inline 2 4 'markdown-math-face))
(defun markdown-occur-headings () ; https://stackoverflow.com/a/24994254/2756250
  "Show the table of contents for the current document."
  (interactive) (occur "#+ ") (other-window 1))
(with-eval-after-load 'markdown-mode
  (set-face-attribute 'markdown-code-face nil :background "#3a3a3a" :extend t) ; lighter gray code block background, extended to window edge
  (set-face-attribute 'markdown-pre-face nil :background "#3a3a3a" :extend t)  ;
  (define-key markdown-mode-map (kbd "C-c C-f") (lookup-key markdown-mode-map (kbd "C-c C-s"))) ; use AUCTeX-like key bindings
  (define-key markdown-mode-map (kbd "C-c C-s") nil)                                            ;
  (define-key markdown-mode-map (kbd "C-c C-b") nil)                                            ;
  (define-key markdown-mode-style-map (kbd "C-b") 'markdown-insert-bold)                        ;
  (define-key markdown-mode-style-map (kbd "C-c") 'markdown-insert-code)                        ;
  (define-key markdown-mode-style-map (kbd "C-e") 'markdown-insert-italic)                      ;
  (define-key markdown-mode-style-map (kbd "C-i") 'markdown-insert-italic)                      ;
  (define-key markdown-mode-style-map (kbd "C-m") 'markdown-insert-highlight)                   ;
  (define-key markdown-mode-style-map (kbd "C-s") 'markdown-insert-strike-through)              ;
  (define-key markdown-mode-style-map (kbd "b") nil)                                            ;
  (define-key markdown-mode-style-map (kbd "c") nil)                                            ;
  (define-key markdown-mode-style-map (kbd "e") nil)                                            ;
  (define-key markdown-mode-style-map (kbd "i") nil)                                            ;
  (define-key markdown-mode-style-map (kbd "m") 'markdown-insert-math-inline)                   ;
  (define-key markdown-mode-style-map (kbd "s") nil)                                            ;
  (define-key markdown-mode-map (kbd "C-c t") 'markdown-occur-headings)
  (define-key markdown-mode-map (kbd "C-c C-p") 'markdown-outline-previous-same-level)
  (define-key markdown-mode-map (kbd "C-c C-n") 'markdown-outline-next-same-level))

;; =========================================================
;; Pandoc
;; =========================================================

;; Notes on pandoc-{revert,load-default}-settings:
;; - In theory, load-default should look for local settings first, then global settings
;; - In practice, only global settings are read, so need to call revert
;; - Must add hooks in (revert, load-default) order so that they're run in (load-default, revert) order
(setq pandoc-data-dir "~/dotfiles/pandoc/pandoc-mode")
(setq pandoc-pdf-viewer "skim")
(add-hook 'pandoc-mode-hook 'pandoc-revert-settings)       ; see notes above
(add-hook 'pandoc-mode-hook 'pandoc-load-default-settings) ;
(with-eval-after-load 'pandoc-mode
  (define-key pandoc-mode-map (kbd "C-c C-c") 'pandoc-run-pandoc)        ; use AUCTeX-like key bindings
  (define-key pandoc-mode-map (kbd "C-c C-v") 'pandoc-view-output))      ;

;; =========================================================
;; Python
;; =========================================================

(defun python-occur-functions-and-classes () ; https://stackoverflow.com/a/24994254/2756250
  "Show a table of contents of function and class definitions for the current document."
  (interactive) (occur "\\bdef\\b\\|^class\\b") (other-window 1))
(setq python-indent-guess-indent-offset-verbose nil) ; https://stackoverflow.com/a/51966682/2756250
(with-eval-after-load 'python
  (define-key python-mode-map (kbd "C-c t") 'python-occur-functions-and-classes))

;; Add Julia-like tab-Unicode substitution
(defun my-latexsub-or-indent ()
  "Replace the LaTeX name before point, such as `\\pi', with its Unicode character from `julia-mode-latexsubs', or else indent the line."
  (interactive "*")
  (let* ((end (point))
         ;; Start of the name: the backslash before point, with no whitespace in between
         (beg (save-excursion
                (skip-chars-backward "^\\\\ \t\n")
                (and (eq (char-before) ?\\) (1- (point)))))
         (name (and beg (buffer-substring-no-properties beg end)))
         (sub (and name (gethash name julia-mode-latexsubs))))
    (if sub
        (progn
          (delete-region beg end)
          (insert sub))
      ;; Indent by the current mode's rules
      (indent-for-tab-command))))
(with-eval-after-load 'python
  (require 'julia-mode)
  (define-key python-mode-map (kbd "TAB") 'my-latexsub-or-indent))

;; =========================================================
;; Stata
;; =========================================================

(add-to-list 'load-path "~/.emacs.d/ado-mode/lisp")
(autoload 'ado-mode "ado-mode" "Stata mode (ado-mode)" t)
(setq auto-mode-alist (cons '("\\.do$" . ado-mode) auto-mode-alist))
(setq ado-close-under-line-flag nil) ; indent close brace at same indent level as open brace
(setq ado-tab-width 4)
(with-eval-after-load 'ado-mode
  (define-key ado-mode-map (kbd "C-c C-c") 'ado-send-command-to-stata)
  (define-key ado-mode-map (kbd "C-c C-a") 'ado-send-buffer-to-stata)
  (define-key ado-mode-map (kbd "TAB") 'ado-indent-region) ; default is ado-indent-line
  (unless (bound-and-true-p xclip-mode)
    (display-warning 'initialization "xclip-mode not active; can't use ado-send-{command,buffer}-to-stata")))
