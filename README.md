# dotfiles

Configuration files for bash, emacs, git, tmux, etc.

## Setup

To set up a new machine:

1. If on MacOS: import [prefs.terminal](https://github.com/pearlzli/dotfiles/blob/master/prefs.terminal). Otherwise, fiddle with the terminal colors (see [colors.md](https://github.com/pearlzli/dotfiles/blob/master/colors.md)) and font (either Consolas or Deja Vu Sans Mono) yourself.

1. If necessary, generate SSH key (`ssh-keygen`) and [add public key to Github](https://github.com/settings/keys).

1. If on MacOS, [install Command-Line Tools without XCode](https://apple.stackexchange.com/a/372486).

1. Clone this repo **using the SSH protocol** (or else you'll have to type in your password to push later).

1. Run `./set_up_machine.sh path/to/dotfile/repo`. (If necessary, `chmod set_up_machine.sh u+x` first.)

1. Add things to `.bashrc-local` like command aliases and environment variables.

1. If on MacOS, set up:
   1. [Keyboard shortcuts](https://support.apple.com/lt-lt/guide/mac-help/mchlp2271/mac): see [mac-keymap.md](https://github.com/pearlzli/dotfiles/blob/master/mac-keymap.md)
   1. [Text replacements](https://support.apple.com/guide/mac-help/back-up-and-share-text-replacements-on-mac-mchl2a7bd795/mac): see [Text Replacements.plist](https://github.com/pearlzli/dotfiles/blob/main/Text%20Replacements.plist)
   1. [Login items](https://support.apple.com/guide/mac-help/change-login-items-extensions-settings-mtusr003/mac): see [mac-login-items.md](https://github.com/pearlzli/dotfiles/blob/master/mac-login-items.md)

1. Install [Vimium](https://chrome.google.com/webstore/detail/vimium/dbepggeogbaibhgnhhndojpepiihcmeb?hl=en) Chrome extension and copy [vimium-keymap.md](https://github.com/pearlzli/dotfiles/blob/master/vimium-keymap.md) into custom key mappings. If on MacOS, [check the "Ignore keyboard layout" advanced setting](https://github.com/philc/vimium/issues/3197#issuecomment-614829140) in order to use mappings involving the meta key.

## Branches

- `main`
- `pre-emacs-24.4`: replaces `with-eval-after-load` ([introduced in Emacs 24.4](https://stackoverflow.com/a/21880276/2756250)) with `eval-after-load`
