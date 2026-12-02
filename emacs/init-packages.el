;;; -*- lexical-binding: t; -*-
;; Package archives and the list of packages to install

;; Add package archives (https://emacs.stackexchange.com/q/268/14500)
;; Use MELPA Stable mirror (https://emacs.stackexchange.com/a/61577/14500)
(add-to-list 'package-archives '("melpa" . "http://www.mirrorservice.org/sites/stable.melpa.org/packages/"))

;; Add NonGNU ELPA, which Emacs 28 and later already include
(add-to-list 'package-archives '("nongnu" . "https://elpa.nongnu.org/nongnu/"))

;; If version < 26.3, disable TLS1.3 (https://melpa.org/#/getting-started, under "Known issues")
(when (version< emacs-version "26.3")
  (setq gnutls-algorithm-priority "NORMAL:-VERS-TLS1.3"))

;; Packages to install
;; package-autoremove removes installed packages that these don't depend on
(setq package-selected-packages
      '(auctex
        beacon
        bind-key
        csv-mode
        ess
        git-modes
        gnu-elpa-keyring-update ; current GPG keys for verifying GNU ELPA packages
        julia-mode
        markdown-mode
        pandoc-mode
        unfill
        xclip
        yaml-mode))

;; Keep package-install and package-delete from saving package-selected-packages through Custom
(advice-add 'package--save-selected-packages :override #'ignore)
