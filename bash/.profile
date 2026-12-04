# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# if running bash
if [ -n "$BASH_VERSION" ]; then
    # include .bashrc if it exists
    if [ -f "$HOME/.bashrc" ]; then
	. "$HOME/.bashrc"
    fi
fi

# set PATH so it includes user's private bin if it exists
if [ -d "$HOME/bin" ] ; then
    PATH="$HOME/bin:$PATH"
fi

# set PATH so it includes user's private bin if it exists
if [ -d "$HOME/.local/bin" ] ; then
    PATH="$HOME/.local/bin:$PATH"
fi

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# Flutter: Android SDK and Edge as the Chromium browser for web targets
export ANDROID_HOME="$HOME/Android/Sdk"

# mise shims: node & friends for apps not started from an interactive shell (launcher, herdr, hooks)
PATH="$HOME/.local/share/mise/shims:$PATH"
export BUN_INSTALL="$HOME/.bun"
PATH="$BUN_INSTALL/bin:$HOME/.opencode/bin:$HOME/go/bin:$PATH"

# per-machine env last, so it can reorder PATH
[ -f ~/.config/host/env ] && . ~/.config/host/env
