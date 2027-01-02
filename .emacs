;;; -*- lexical-binding: t; -*-

;; =========================================================
;; Setup
;; =========================================================

;; Find settings files and libraries in the dotfiles repo's emacs directory
;; ~/.emacs is a symlink into the repo, so find the repo from this file's true name
(let ((repo-dir (file-name-directory (file-truename load-file-name))))
  (add-to-list 'load-path (expand-file-name "emacs" repo-dir)))

;; Initialize installed packages before configuring them (automatic since Emacs 27)
(require 'package)
(when (< emacs-major-version 27)
  (package-initialize))

;; Set package archives and package-selected-packages
(load "init-packages.el")

;; User details
(setq user-full-name "Pearl Li")
(setq user-mail-address "pearlzli16@gmail.com")

;; =========================================================
;; Editing
;; =========================================================

;; Use C-u for undo
;; C-/ doesn't work on OS X (see https://github.com/bbatsov/prelude/issues/327)
(bind-key* "C-u" 'undo)

;; Let emacs kill ring use clipboard
;; Nice to have in general; needed for sending commands to Stata in ado-mode
(when (cl-some 'executable-find
               '("xclip" ; X11
                 "pbcopy" ; OS X
                 "getclip")) ; Cygwin
  (xclip-mode t))

;; Display tab characters 4 columns wide
(setq-default tab-width 4)

;; Indent with spaces, not tab characters
(setq-default indent-tabs-mode nil)

;; Indent/outdent current line/region with M-} and M-{
;; These key bindings were originally used for forward-paragraph and backward-paragraph
;; Would prefer M-] and M-[, but the latter is forbidden
;; https://emacs.stackexchange.com/a/48739/14500
(defun my-indent-region-or-line ()
  "Indent the region by 4 spaces.
If there's no active region, indent the current line instead."
  (interactive)
  (let (beg end)
    (if (region-active-p)
        (setq beg (region-beginning) end (region-end))
      (setq beg (line-beginning-position) end (line-end-position)))
    (indent-rigidly beg end 4)
    (setq deactivate-mark nil)))
(defun my-outdent-region-or-line ()
  "Outdent the region by 4 spaces.
If there's no active region, outdent the current line instead."
  (interactive)
  (let (beg end)
    (if (region-active-p)
        (setq beg (region-beginning) end (region-end))
      (setq beg (line-beginning-position) end (line-end-position)))
    (indent-rigidly beg end -4)
    (setq deactivate-mark nil)))
(bind-key* "M-}" 'my-indent-region-or-line)
(bind-key* "M-{" 'my-outdent-region-or-line)

;; Comment current line if no active region
;; https://stackoverflow.com/a/9697222/2756250
(defun comment-or-uncomment-region-or-line ()
  "Comment or uncomment the region.
If there's no active region, comment or uncomment the current
line instead."
  (interactive)
  (let (beg end)
    (if (region-active-p)
        (setq beg (region-beginning) end (region-end))
      (setq beg (line-beginning-position) end (line-end-position)))
    (comment-or-uncomment-region beg end)))
(bind-key* "M-;" 'comment-or-uncomment-region-or-line)

;; Delete trailing whitespace upon saving
(add-hook 'before-save-hook 'delete-trailing-whitespace)

;; Turn many spaces into just one space in a highlighted region
(defun just-one-space-in-region (beg end)
  "Replace each run of whitespace in the region with a single space.
When called from Lisp, operate on the text between BEG and END."
  (interactive "r")
  (save-excursion
    (save-restriction
      (narrow-to-region beg end)
      (goto-char (point-min))
      (while (re-search-forward "\\s-+" nil t)
        (replace-match " ")))))
(global-set-key (kbd "C-x SPC") 'just-one-space-in-region)

;; Add missing rules to TeX input method
;; https://www.emacswiki.org/emacs/TeXInputMethod
(with-temp-buffer
  (activate-input-method "TeX")
  (let ((quail-current-package (assoc "TeX" quail-package-alist)))
    (quail-define-rules
     ((append . t))
     ("\\Phi" "Φ") ("\\bar" "̄") ("\\hat" "̂") ("\\tilde" "̃") ("\\hi" "̅") ("\\lo" "̲"))))

;; =========================================================
;; Files and buffers
;; =========================================================

;; Don't prompt when opening a symlink
(setq vc-follow-symlinks nil)

;; Move backup files to central location
;; https://stackoverflow.com/a/2680682/2756250
(setq backup-directory-alist '(("." . "~/.emacs.d/backup"))
      backup-by-copying t    ; don't delink hardlinks
      version-control t      ; use version numbers on backups
      delete-old-versions t  ; automatically delete excess backups
      kept-new-versions 10   ; how many of the newest versions to keep
      kept-old-versions 5)   ; and how many of the old
(setq auto-save-file-name-transforms
      `((".*" , "~/.emacs.d/backup/" t)))
(setq auto-save-list-file-prefix nil)

;; Reload .emacs with C-x C-e (originally bound to eval-last-sexp)
(bind-key* "C-x C-e" (lambda () (interactive) (load-file "~/.emacs")))

;; Reload the current file with C-x C-r, asking first only if the buffer has unsaved changes
;; Define revert-buffer-quick on Emacs versions before 29, which lack it
(when (< emacs-major-version 29)
  (defun revert-buffer-quick (&optional auto-save)
    "Revert the current buffer, asking for confirmation only if needed.
Revert without asking if the buffer is visiting a file and has no
unsaved changes.  With a prefix argument AUTO-SAVE, offer to
revert from the auto-save file if it is newer than the file."
    (interactive "P")
    (if (and buffer-file-name (not (buffer-modified-p)))
        (progn
          (revert-buffer (not auto-save) t)
          (message "Reverted buffer"))
      (revert-buffer (not auto-save)))))
(bind-key* "C-x C-r" 'revert-buffer-quick)

;; Delete file and buffer
;; http://emacsredux.com/blog/2013/04/03/delete-file-and-buffer/
(defun delete-file-and-buffer ()
  "Kill the current buffer and delete the file it is visiting."
  (interactive)
  (let ((filename (buffer-file-name)))
    (when filename
      (if (vc-backend filename)
          (vc-delete-file filename)
        (if (yes-or-no-p "Really delete file and kill buffer? ")
            (progn
              (delete-file filename)
              (message "Deleted file %s" filename)
              (kill-buffer))
          (message "Did not delete file %s" filename))))))
(bind-key* "C-c D"  'delete-file-and-buffer)

;; Rename the current file and its buffer with C-c R
;; Define rename-visited-file on Emacs versions before 29, which lack it
(when (< emacs-major-version 29)
  (defun rename-visited-file (new-location)
    "Rename the file visited by the current buffer to NEW-LOCATION.
Then visit the file at its new location."
    (interactive (list (read-file-name "Rename visited file to: ")))
    ;; Given a directory, keep the file's name and move it there
    (when (and buffer-file-name (file-directory-p new-location))
      (setq new-location
            (expand-file-name (file-name-nondirectory buffer-file-name) new-location)))
    (when (and buffer-file-name (file-exists-p buffer-file-name))
      (rename-file buffer-file-name new-location))
    (set-visited-file-name new-location nil t)))
(bind-key* "C-c R" 'rename-visited-file)

;; Unique buffer names, e.g. filename<dir1> and filename<dir2> (default since Emacs 24.4)
(when (version< emacs-version "24.4")
  (require 'uniquify)
  (setq uniquify-buffer-name-style 'post-forward-angle-brackets))

;; =========================================================
;; Navigation
;; =========================================================

;; Use M-n and M-p to move forward and back 10 lines
;; Use M-F and M-B to move forward and back 20 characters
;; https://stackoverflow.com/a/2657587
(bind-key* "M-n" (lambda () (interactive) (next-line 10)))
(bind-key* "M-p" (lambda () (interactive) (previous-line 10)))
(bind-key* "M-F" (lambda () (interactive) (forward-char 20)))
(bind-key* "M-B" (lambda () (interactive) (backward-char 20)))

;; Rebind minibuffer history browsing to C-n and C-p (originally M-n and M-p)
;; https://www.emacswiki.org/emacs/MinibufferHistory
(define-key minibuffer-local-map (kbd "C-n") 'next-history-element)
(define-key minibuffer-local-map (kbd "C-p") 'previous-history-element)

;; Mouse support
(unless window-system
  (xterm-mouse-mode t)
  (require 'mwheel) ; in case emacs install is missing mouse-wheel-mode autoload
  (mouse-wheel-mode t)
  (bind-key* [mouse-4] (lambda () (interactive) (scroll-down 1)))
  (bind-key* [mouse-5] (lambda () (interactive) (scroll-up 1))))

;; Unbind C-o (insertline, but I use C-o as my tmux prefix)
(global-unset-key (kbd "C-o"))

;; Use C-x h and C-x v to split windows horizontally and vertically, mirroring tmux key bindings
(global-unset-key (kbd "C-x 2")) ; formerly split-window-below
(global-unset-key (kbd "C-x 3")) ; formerly split-window-right
(bind-key* "C-x h" 'split-window-right)
(bind-key* "C-x v" 'split-window-below)

;; Zoom in and out of panes like tmux zoom
;; https://github.com/kaushalmodi/.emacs.d/blob/master/setup-files/setup-windows-buffers.el#L481-L501
(defvar toggle-zoom-buffer--buffer-name nil
  "Name of the buffer on which `toggle-zoom-buffer' is called.")
(defvar toggle-zoom-buffer--window-configuration nil
  "Window configuration before `toggle-zoom-buffer' was called.")
(defun toggle-zoom-buffer (&optional force-one-window)
  "Toggle between only the selected window and the earlier layout.
If the frame has several windows, or with a prefix argument
FORCE-ONE-WINDOW, save the window configuration and delete the
other windows.  Otherwise, restore the saved configuration."
  (interactive "P")
  (if (or (null (one-window-p))
          force-one-window)
      (progn
        (setq toggle-zoom-buffer--buffer-name (buffer-name))
        (setq toggle-zoom-buffer--window-configuration (current-window-configuration))
        (delete-other-windows))
    (progn
      (when toggle-zoom-buffer--buffer-name
        (set-window-configuration toggle-zoom-buffer--window-configuration)
        (switch-to-buffer toggle-zoom-buffer--buffer-name)))))
(bind-key* "C-c z" 'toggle-zoom-buffer)

;; =========================================================
;; Display
;; =========================================================

;; Show row and column numbers in bottom bar
;; https://stackoverflow.com/a/43902887/2756250
;; Count columns from 1 (%C) rather than 0 (%c)
(column-number-mode t)
(when (>= emacs-major-version 26)
  (if (>= emacs-major-version 28)
      (progn
        (setq mode-line-position-column-format '(" C%C"))
        (setq mode-line-position-column-line-format '(" (%l,%C)")))
    (setq column-number-indicator-zero-based nil)))

;; Show line numbers; toggle with C-x l
;; display-line-numbers-mode was added in Emacs 26; older versions use linum-mode
(if (>= emacs-major-version 26)
    (progn
      (global-display-line-numbers-mode t)
      (bind-key* "C-x l" 'display-line-numbers-mode))
  (global-linum-mode t)
  (setq linum-format "%4d ")
  (bind-key* "C-x l" 'linum-mode))

;; Highlight selections (default since Emacs 23) in inverse video
;; Turn off default yellow background color (would become foreground color in inverse video)
(when (< emacs-major-version 23)
  (transient-mark-mode t))
(set-face-attribute 'region nil :inverse-video t :background 'unspecified)

;; Highlight matching and mismatched parentheses (default since Emacs 28)
(when (< emacs-major-version 28)
  (show-paren-mode t))
(setq show-paren-delay 0)
(set-face-background 'show-paren-match "brightblack")
(set-face-background 'show-paren-mismatch "red")

;; Highlight trailing whitespace
(setq-default show-trailing-whitespace t)
(set-face-background 'trailing-whitespace "brightred")

;; Highlight cursor
;; Requires `after-focus-change-function`, introduced in emacs 27
;; https://github.com/Malabarba/beacon/issues/87
(when (>= emacs-major-version 27)
  (beacon-mode t)
  (setq beacon-size 40)
  (bind-key* "M-o" 'beacon-blink))

;; Set syntax highlighting colors
(set-face-foreground 'font-lock-builtin-face "brightmagenta")
(set-face-foreground 'font-lock-comment-face "green")
(set-face-foreground 'font-lock-constant-face "brightcyan")
(set-face-foreground 'font-lock-function-name-face "blue")
(set-face-foreground 'font-lock-keyword-face "brightblue")
(set-face-foreground 'font-lock-string-face "brightred")
(set-face-foreground 'font-lock-type-face "brightcyan")
(set-face-foreground 'font-lock-variable-name-face "yellow")

;; Show the minibuffer prompt in bright blue
(set-face-foreground 'minibuffer-prompt "brightblue")

;; =========================================================
;; Variables and faces set by Custom
;; =========================================================

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

;; =========================================================
;; Mode-specific and local settings
;; =========================================================

;; Load settings for specific modes, e.g. Julia mode
(load "init-modes.el")

;; Load local settings last so they can override anything above
(load "~/.emacs-local.el")
