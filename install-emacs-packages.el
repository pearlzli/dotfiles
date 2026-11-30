(require 'package)
(package-initialize)

;; Set package archives and package-selected-packages
(load (expand-file-name ".emacs-packages.el" (file-name-directory load-file-name)))

(when (version< emacs-version "26.3")
  ; Fix "Failed to download 'gnu' archive" error
  ; https://stackoverflow.com/a/58236306
  ; https://elpa.gnu.org/packages/gnu-elpa-keyring-update.html
  (unless (package-installed-p 'gnu-elpa-keyring-update)
    (setq package-check-signature nil)
    (package-install 'gnu-elpa-keyring-update)
    (setq package-check-signature t)))

(package-refresh-contents)

; Install packages that aren't already installed
; https://stackoverflow.com/a/39891192
(dolist (pkg package-selected-packages)
  (unless (package-installed-p pkg)
    (condition-case err
        (package-install pkg)
      (error (message "Skipping %s: %s" pkg (error-message-string err))))))
