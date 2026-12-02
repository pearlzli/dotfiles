;;; -*- lexical-binding: t; -*-

;; Added by Package.el.  This must come before configurations of
;; installed packages.  Don't delete this line.  If you don't want it,
;; just comment it out by adding a semicolon to the start of the line.
;; You may delete these explanatory comments.
(package-initialize)

;; Set package archives and package-selected-packages
(load "~/.emacs-packages.el")

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; BASIC EDITING
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; User details
(setq user-full-name "Pearl Li")
(setq user-mail-address "pearlzli16@gmail.com")

;; Tabs
(setq-default tab-width 4)
(setq-default indent-tabs-mode nil)

;; Don't prompt when opening a symlink
(setq vc-follow-symlinks nil)

;; Mouse support
(unless window-system
  (xterm-mouse-mode t)
  (require 'mwheel) ; in case emacs install is missing mouse-wheel-mode autoload
  (mouse-wheel-mode t)
  (bind-key* [mouse-4] (lambda () (interactive) (scroll-down 1)))
  (bind-key* [mouse-5] (lambda () (interactive) (scroll-up 1))))

;; Highlight cursor
;; Requires `after-focus-change-function`, introduced in emacs 27
;; https://github.com/Malabarba/beacon/issues/87
(when (>= emacs-major-version 27)
  (beacon-mode t)
  (setq beacon-size 40)
  (bind-key* "M-o" 'beacon-blink))

;; Let emacs kill ring use clipboard
;; Nice to have in general; needed for sending commands to Stata in ado-mode
(when (cl-some 'executable-find
             '("xclip" ; X11
               "pbcopy" ; OS X
               "getclip")) ; Cygwin
  (xclip-mode t))

;; Comment current line if no active region
;; https://stackoverflow.com/a/9697222/2756250
(defun comment-or-uncomment-region-or-line ()
    "Comment or uncomment the region or the current line if there's no active region."
    (interactive)
    (let (beg end)
        (if (region-active-p)
            (setq beg (region-beginning) end (region-end))
            (setq beg (line-beginning-position) end (line-end-position)))
        (comment-or-uncomment-region beg end)))
(bind-key* "M-;" 'comment-or-uncomment-region-or-line)

;; Indent/outdent current line/region with M-} and M-{
;; These key bindings were originally used for forward-paragraph and backward-paragraph
;; Would prefer M-] and M-[, but the latter is forbidden
;; https://emacs.stackexchange.com/a/48739/14500
(defun my-indent-region-or-line ()
  "Indent the region (or the current line if there's no active region) by 4 spaces."
  (interactive)
    (let (beg end)
        (if (region-active-p)
            (setq beg (region-beginning) end (region-end))
            (setq beg (line-beginning-position) end (line-end-position)))
        (indent-rigidly beg end 4)
        (setq deactivate-mark nil)))
(defun my-outdent-region-or-line ()
  "Outdent the region (or the current line if there's no active region) by 4 spaces."
  (interactive)
    (let (beg end)
        (if (region-active-p)
            (setq beg (region-beginning) end (region-end))
            (setq beg (line-beginning-position) end (line-end-position)))
        (indent-rigidly beg end -4)
        (setq deactivate-mark nil)))
(bind-key* "M-}" 'my-indent-region-or-line)
(bind-key* "M-{" 'my-outdent-region-or-line)

;; Move backup files to central location
;; https://stackoverflow.com/a/2680682/2756250
(setq backup-directory-alist '(("." . "~/.emacs.d/backup"))
  backup-by-copying t    ; don't delink hardlinks
  version-control t      ; use version numbers on backups
  delete-old-versions t  ; automatically delete excess backups
  kept-new-versions 10   ; how many of the newest versions to keep
  kept-old-versions 5    ; and how many of the old
  )
(setq auto-save-file-name-transforms
      `((".*" , "~/.emacs.d/backup/" t)))
(setq auto-save-list-file-prefix nil)

;; Unbind C-o (insertline, but I use C-o as my tmux prefix)
(global-unset-key (kbd "C-o"))

;; Use C-u for undo
;; C-/ doesn't work on OS X (see https://github.com/bbatsov/prelude/issues/327)
(bind-key* "C-u" 'undo)

;; Use M-n and M-p to move forward and back 10 lines
;; Use M-F and M-B to move forward and back 20 characters
;; https://stackoverflow.com/a/2657587
(bind-key* "M-n" (lambda () (interactive) (next-line 10)))
(bind-key* "M-p" (lambda () (interactive) (previous-line 10)))
(bind-key* "M-F" (lambda () (interactive) (forward-char 20)))
(bind-key* "M-B" (lambda () (interactive) (backward-char 20)))

;; Use C-x h and C-x v to split windows horizontally and vertically, mirroring
;;   tmux key bindings
(global-unset-key (kbd "C-x 2")) ; formerly split-window-below
(global-unset-key (kbd "C-x 3")) ; formerly wplit-window-right
(bind-key* "C-x h" 'split-window-right)
(bind-key* "C-x v" 'split-window-below)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; ADVANCED EDITING
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Reload .emacs with C-x C-e (originally bound to eval-last-sexp)
(bind-key* "C-x C-e" (lambda () (interactive) (load-file "~/.emacs")))

;; Reload current file if buffer not modified
;; https://emacs.stackexchange.com/a/171/14500
;; Bind to C-x C-r (originally bound to find-file-read-only)
(defun revert-buffer-no-confirm ()
    "Revert buffer without asking for confirmation."
    (interactive)
    (progn
      (revert-buffer t (not (buffer-modified-p)) t)
      (message "Reloaded file %s" buffer-file-name)))
(bind-key* "C-x C-r" 'revert-buffer-no-confirm)

;; Rebind minibuffer history browsing to C-n and C-p (originally M-n and M-p)
;; https://www.emacswiki.org/emacs/MinibufferHistory
(define-key minibuffer-local-map (kbd "C-n") 'next-history-element)
(define-key minibuffer-local-map (kbd "C-p") 'previous-history-element)

;; Add missing rules to TeX input method
;; https://www.emacswiki.org/emacs/TeXInputMethod
(with-temp-buffer
  (activate-input-method "TeX")
  (let ((quail-current-package (assoc "TeX" quail-package-alist)))
    (quail-define-rules
     ((append . t))
     ("\\Phi" "Φ") ("\\bar" "̄") ("\\hat" "̂") ("\\tilde" "̃") ("\\hi" "̅") ("\\lo" "̲"))))

;; Delete trailing whitespace upon saving
(add-hook 'before-save-hook 'delete-trailing-whitespace)

;; Turn many spaces into just one space in a highlighted region
(defun just-one-space-in-region (beg end)
  "Replace all whitespace in the region with single spaces."
  (interactive "r")
  (save-excursion
    (save-restriction
      (narrow-to-region beg end)
      (goto-char (point-min))
      (while (re-search-forward "\\s-+" nil t)
        (replace-match " ")))))
(global-set-key (kbd "C-x SPC") 'just-one-space-in-region)

;; Delete file and buffer
;; http://emacsredux.com/blog/2013/04/03/delete-file-and-buffer/
(defun delete-file-and-buffer ()
  "Kill the current buffer and deletes the file it is visiting."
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

;; Rename file and buffer
;; http://steve.yegge.googlepages.com/my-dot-emacs-file
(defun rename-file-and-buffer (new-name)
  "Rename both the current buffer and the file it's visiting to NEW-NAME."
  (interactive "sNew name: ")
  (let ((name (buffer-name))
        (filename (buffer-file-name)))
    (if (not filename)
        (message "Buffer '%s' is not visiting a file!" name)
      (if (get-buffer new-name)
          (message "A buffer named '%s' already exists!" new-name)
        (progn
          (rename-file filename new-name 1)
          (rename-buffer new-name)
          (set-visited-file-name new-name)
          (set-buffer-modified-p nil))))))
(bind-key* "C-c R" 'rename-file-and-buffer)

;; Clean handwriting converted to text
(defun clean-handwriting()
  "Clean handwriting converted to text."
  (interactive)
  (let ((filename (buffer-file-name)))
    (progn
      (shell-command (format "~/dotfiles/clean_handwriting.sh %s" filename))
      (revert-buffer-no-confirm))))

;; Zoom in and out of panes like tmux zoom
;; https://github.com/kaushalmodi/.emacs.d/blob/master/setup-files/setup-windows-buffers.el#L481-L501
(defvar toggle-zoom-buffer--buffer-name nil
  "Name of the buffer on which toggle-zoom-buffer is called.")
(defvar toggle-zoom-buffer--window-configuration nil
  "Window configuration before toggle-zoom-buffer was called.")
(defun toggle-zoom-buffer (&optional force-one-window)
  "Toggle the frame state between deleting all windows other than the current window and the window state prior to that."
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

;; Turn keymap numbers into key sequences
;; https://emacs.stackexchange.com/a/38518/14500
(defun keymap-number-to-char (number)
  "Display key sequence associated with keymap number."
  (interactive "sNumber: ")
  (message "Key is %s" (single-key-description (string-to-number number))))
(defun keymap-number-to-char-buffer (&optional undo)
  "Change keymap numbers in buffer to characters. For example, display 24 as C-x."
  (interactive "P")
  (if undo
      (remove-overlays nil nil 'chunyang-show-number-as-char t)
    (save-excursion
      (goto-char (point-min))
      (let (ov)
        (while (re-search-forward "[0-9]+" nil :no-error)
          (setq ov (make-overlay (match-beginning 0) (match-end 0)))
          (overlay-put ov 'display (single-key-description
                                    (string-to-number (match-string 0))))
          (overlay-put ov 'chunyang-show-number-as-char t))))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DISPLAY
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Highlight selections
(transient-mark-mode t)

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

;; Show line numbers
(if (>= emacs-major-version 26)
    ;; display-line-numbers-mode was added in Emacs 26
    (progn
      (global-display-line-numbers-mode t)
      (bind-key* "C-x l" 'display-line-numbers-mode))
  ;; Older versions use linum-mode
  (global-linum-mode t)
  (setq linum-format "%4d ")
  (bind-key* "C-x l" 'linum-mode))

;; Unique buffer names, e.g. filename<dir1> and filename<dir2>
(require 'uniquify)
(setq uniquify-buffer-name-style (quote post-forward-angle-brackets))

;; Highlight matching and mismatched parentheses
(show-paren-mode t)
(setq show-paren-delay 0)

;; Highlight trailing whitespace
(setq-default show-trailing-whitespace t)

;; Colors
(set-face-attribute 'region nil :inverse-video t)
(set-face-background 'show-paren-match "brightblack")
(set-face-background 'show-paren-mismatch "red")
(set-face-background 'trailing-whitespace "brightred")
(set-face-foreground 'font-lock-builtin-face "brightmagenta")
(set-face-foreground 'font-lock-comment-face "green")
(set-face-foreground 'font-lock-constant-face "brightcyan")
(set-face-foreground 'font-lock-function-name-face "blue")
(set-face-foreground 'font-lock-keyword-face "brightblue")
(set-face-foreground 'font-lock-string-face "brightred")
(set-face-foreground 'font-lock-type-face "brightcyan")
(set-face-foreground 'font-lock-variable-name-face "yellow")
(set-face-foreground 'minibuffer-prompt "brightblue")
(set-face-background 'region "yellow")

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; CUSTOM VARIABLES
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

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

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; MODE-SPECIFIC AND LOCAL SETTINGS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Load custom modes, e.g. Julia mode
(load "~/.emacs-modes.el")

;; Load local settings last so they can override anything above
(load "~/.emacs-local.el")
