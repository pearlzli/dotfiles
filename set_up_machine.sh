#!/bin/bash

# set_up_machine.sh
#   Set up (nearly) everything for a new machine. Install Homebrew (and use
#   it to install other things) if on MacOS, link dotfiles, and install Emacs
#   packages.
#
#   Usage:
#     ./set_up_machine.sh path/to/dotfile/repo


################################################################################
# Define helper functions
################################################################################

# Colors
# https://stackoverflow.com/questions/2924697/how-does-one-output-bold-text-in-bash
normal=$(tput sgr0)
red=$(tput setaf 1)
green=$(tput setaf 2)

# Location of dotfiles repo
if [ -z "$1" ]; then
    echo "${red}Run script using ./init.sh path/to/dotfiles/repo${normal}"
    exit 1
fi
dotfile_dir=$1

# Check if something is installed
# Usage: is_installed <program>
# https://stackoverflow.com/a/677212
is_installed() {
    command -v "$1" >/dev/null 2>&1
}

# Make file if it doesn't already exist
# Usage: maybe_touch <path>
maybe_touch() {
    if [ ! -f "$1" ]; then
        mkdir -p "$(dirname $1)"
        touch "$1"
        if [ "$?" -eq 0 ]; then
            echo "${green}Created $1${normal}"
        else
            echo "${red}Could not create $1${normal}"
        fi
    fi
}

# Make directory if it doesn't already exist
# Usage: maybe_mkdir <path>
maybe_mkdir() {
    if [ ! -d "$1" ]; then
        mkdir -p "$1"
        if [ "$?" -eq 0 ]; then
            echo "${green}Created $1${normal}"
        else
            echo "${red}Could not create $1${normal}"
        fi
    fi
}

# Create symlinks verbosely
# Usage: try_symlink <src> <dst=src>
# Performs: ln -s "$dotfile_dir/$src" "$(pwd)/$dst"
# See https://stackoverflow.com/a/33419280 for reference on bash optional arguments
try_symlink() {
    src=$1
    dst=${2:-$src}
    if [ -L "$dst" ]; then
        echo "${red}Did not link $(pwd)/$dst: symlink already exists${normal}"
    elif [ ! -f "$src" ]; then
        ln -s "$dotfile_dir/$src" "$dst"
        if [ "$?" -eq 0 ]; then
            echo "${green}Linked $(pwd)/$dst -> $dotfile_dir/$src${normal}"
        else
            echo "${red}Could not link $(pwd)/$dst${normal}"
        fi
    else
        echo "${red}Did not link $dst: non-symlink file already exists. Merge $dst into $dotfile_dir/$src first and then delete $dst before retrying${normal}"
    fi
}

# Set environment variable verbosely
# Usage: try_setenv <variable> <value>
try_setenv() {
    var=$1
    val=$2
    if [ -z "$var" ]; then
        echo "export $var=\"$val\"" >> "$HOME/.bashrc-local"
        if [ "$?" -eq 0 ]; then
            echo "${green}Set $var to $val in $HOME/.bashrc-local${normal}"
        else
            echo "${red}Could not set $var to $val in $HOME/.bashrc-local${normal}"
        fi
    else
        echo "${red}Did not set $var to $val in $HOME/.bashrc-local: already has a value${normal}"
    fi
}

# Add to PATH environment variable verbosely
# Usage: try_addpath <dir> <front>
try_addpath() {
    dir=$1
    front=$2 # whether to add dir to front of PATH
    if [ -z "$(grep $dir $HOME/.bashrc-local)" ]; then
        if [ $front -eq 1 ]; then
            echo "export PATH=$dir:\$PATH" >> "$HOME/.bashrc-local"
        else
            echo "export PATH=\$PATH:$dir" >> "$HOME/.bashrc-local"
        fi
        if [ "$?" -eq 0 ]; then
            echo "${green}Added $dir to PATH in $HOME/.bashrc-local${normal}"
        else
            echo "${red}Could not add $dir to PATH in $HOME/.bashrc-local${normal}"
        fi
    else
        echo "${red}Did not add $dir to PATH in $HOME/.bashrc-local: already there${normal}"
    fi
}

# Length of time before timing out
timeout_length="30s"

# Print result of timeout downloading
# Usage: timeout_result <retcode> <filename>
function timeout_result {
    if [ $1 -eq 124 ]; then
        echo "${red}Killed downloading $2: timed out${normal}"
    elif [ $1 -ne 0 ]; then
        echo "${red}Could not download $2${normal}"
    else
        echo "${green}Successfully downloaded $2${normal}"
    fi
}


################################################################################
# Install OS-specific things
################################################################################

case $OSTYPE in
    darwin*) # MacOS
        if ! is_installed brew; then
            # Install Homebrew
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

            # Add Homebrew to PATH
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.profile"
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi

        brew install coreutils # GNU file, shell, and text utilities
        brew install emacs
        brew install gh # GitHub CLI
        brew install git
        brew install ipython
        brew install jupyterlab
        brew install pandoc
        brew install pdfsandwich # PDF OCR
        brew install python
        brew install rename
        brew install tmux
        brew install uv # Python package manager
        brew install wget
        brew install --cask mactex-no-gui
        brew install --cask skim

        # The following are easier to build using Brew than in Julia
        brew install gcc   # HDF5.jl
        brew install cmake # Polynomials.jl

        # Install each Claude skill's Homebrew dependencies
        for brewfile in "$dotfile_dir"/claude-skills/*/Brewfile; do
            [ -f "$brewfile" ] || continue
            skill=$(basename "$(dirname "$brewfile")")
            if brew bundle --file="$brewfile" --no-upgrade; then
                echo "${green}Installed Homebrew dependencies of skill $skill${normal}"
            else
                echo "${red}Could not install Homebrew dependencies of skill $skill${normal}"
            fi
        done

        # Build the uv environment of each Claude skill script with a PEP 723 header
        find "$dotfile_dir/claude-skills" -name "*.py" | while read -r script; do
            grep -q "^# /// script" "$script" || continue
            if uv sync --script "$script"; then
                echo "${green}Installed Python dependencies of $script${normal}"
            else
                echo "${red}Could not install Python dependencies of $script${normal}"
            fi
        done

        # Set environment variables
        try_addpath "/Library/TeX/texbin" 0
        try_setenv "JUPYTER" "/opt/homebrew/bin/jupyter"
        try_setenv "JUPYTER_PATH" "/opt/homebrew/share/jupyter"
        try_setenv "JUPYTERLAB_DIR" "/opt/homebrew/share/jupyter/lab"

        # Copy SF Mono font for use in non-Terminal apps (symlinking doesn't seem like enough)
        # https://osxdaily.com/2018/01/07/use-sf-mono-font-mac/
        # https://apple.stackexchange.com/a/376828
        cp /System/Applications/Utilities/Terminal.app/Contents/Resources/Fonts/SF-Mono-*.otf "$HOME/Library/Fonts/"
        if [ "$?" -eq 0 ]; then
            echo "${green}Copied SF Mono font files to $HOME/Library/Fonts${normal}"
        else
            echo "${red}Could not copy SF Mono font files to $HOME/Library/Fonts${normal}"
        fi

        # Copy Mac key bindings
        maybe_mkdir "$HOME/Library/KeyBindings"
        cp "$dotfile_dir/DefaultKeyBinding.dict" "$HOME/Library/KeyBindings"

        # Symlink Mac keyboard layouts
        cd "$HOME/Library/Keyboard Layouts"
        try_symlink "$dotfile_dir/MyLayout.keylayout" "MyLayout.keylayout"

        # Symlink/copy AppleScripts
        services_dir="$HOME/Library/Services/"
        cp -r "$dotfile_dir/applescripts/Make Desktop alias.workflow" services_dir
        cp -r "$dotfile_dir/applescripts/Open in Chrome.workflow" services_dir
        cp -r "$dotfile_dir/applescripts/Open in Skim.workflow" services_dir
        cp -r "$dotfile_dir/applescripts/Open in TextEdit.workflow" services_dir

        my_timeout="gtimeout $timeout_length"
        ;;

    linux-gnu*)
        apt-get update

        if ! is_installed bc; then
            apt-get install bc
            if [ "$?" -eq 0 ]; then
                echo "${green}Installed bc${normal}"
            else
                echo "${red}Could not install bc${normal}"
            fi
        fi

        my_timeout="timeout $timeout_length"
        ;;

    *)
        my_timeout="timeout $timeout_length"
        ;;
esac


################################################################################
# Link dotfiles
################################################################################

cd $HOME

# Create symlinks
for file in ".bashrc" ".tmux.conf" ".emacs" ".gitconfig" ".condarc"; do
    try_symlink "$file"
done

# Create local dotfiles if they don't already exist
for file in ".bashrc-local" ".emacs-local.el" ".gitconfig-local"; do
    maybe_touch "$file"
done

# Pre-commit hook
chmod u+x "$dotfile_dir/pre-commit"
cd "$dotfile_dir/.git/hooks"
try_symlink "pre-commit"

# Claude Code startup
maybe_mkdir "$HOME/.claude"
cd "$HOME/.claude"
try_symlink "CLAUDE.md" "CLAUDE.md"
try_symlink "claude-keymap.json" "keybindings.json"
maybe_mkdir "$HOME/.claude/themes"
cd "$HOME/.claude/themes"
try_symlink "claude-theme.json" "my-theme.json"
maybe_mkdir "$HOME/.claude/skills"
cd "$HOME/.claude/skills"
for skill_dir in "$dotfile_dir"/claude-skills/*/; do
    [ -d "$skill_dir" ] || continue
    skill=$(basename "$skill_dir")
    # ln -s into an existing real directory would nest the link inside it
    if [ -d "$skill" ] && [ ! -L "$skill" ]; then
        echo "${red}Did not link $(pwd)/$skill: non-symlink directory already exists. Merge $skill into $dotfile_dir/claude-skills/$skill first and then delete $skill before retrying${normal}"
    else
        try_symlink "claude-skills/$skill" "$skill"
    fi
done

# Julia startup
maybe_mkdir "$HOME/.julia/config"
cd "$HOME/.julia/config"
try_symlink "startup.jl"
try_symlink "startup_ijulia.jl"

# Python startup
maybe_mkdir "$HOME/.ipython/profile_default"
cd "$HOME/.ipython/profile_default"
try_symlink "ipython_config.py"

# JupyterLab keyboard shortcuts
shortcuts_dir="$HOME/.jupyter/lab/user-settings/@jupyterlab/shortcuts-extension"
maybe_mkdir "$shortcuts_dir"
cd "$shortcuts_dir"
try_symlink "jupyterlab-keymap.json" "shortcuts.jupyterlab-settings"

# JupyterLab extension
case "$OSTYPE" in
    darwin*) labextensions_dir="$HOME/Library/Jupyter/labextensions" ;;
    *)       labextensions_dir="$HOME/.local/share/jupyter/labextensions" ;;
esac
maybe_mkdir "$labextensions_dir"
cd "$labextensions_dir"
try_symlink "my-jupyterlab-emacskeys/labextension" "my-jupyterlab-emacskeys"

# Stata startup
maybe_mkdir "$HOME/Documents/Stata"
cd "$HOME/Documents/Stata"
try_symlink "profile.do"

# TeX files
cd $dotfile_dir
texfiles=$(find tex/latex -name *.cls -o -name *.sty)
bstfiles=$(find bibtex/bst -name *.bst)

if is_installed kpsewhich; then
    texdir=$(kpsewhich -var-value=TEXMFHOME)
    maybe_mkdir "$texdir"

    # Style and class files
    maybe_mkdir "$texdir/tex/latex"
    cd "$texdir"
    for file in $texfiles; do
        try_symlink "$file"
    done

    # Bibliography style files
    maybe_mkdir "$texdir/bibtex/bst"
    cd "$texdir"
    for file in "$bstfiles"; do
        try_symlink $file
    done
else
    echo "${red}Didn't link TeX files: make sure /Library/TeX/texbin is in PATH and re-run init.sh${normal}"
fi

# Pandoc templates
maybe_mkdir "$HOME/.pandoc"
maybe_mkdir "$HOME/.pandoc/templates"
cd "$HOME/.pandoc/templates"
try_symlink "pandoc/templates/GitHub.html5" "GitHub.html5"


################################################################################
# Install OS-agnostic things
################################################################################

cd "$HOME"

# Create .emacs.d if it doesn't already exist
maybe_mkdir "$HOME/.emacs.d"
maybe_mkdir "$HOME/.emacs.d/backup"

cd "$HOME/.emacs.d"

# Install Emacs packages from package manager
emacs --script "$dotfile_dir/emacs/install-packages.el"

# Install Emacs Stata mode from GitHub
$my_timeout git clone "https://github.com/louabill/ado-mode.git"
timeout_result "$?" "ado-mode"
