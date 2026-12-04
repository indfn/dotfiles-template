# bash reads this instead of ~/.profile in login shells. Tool paths first, then ~/.profile,
# which applies the per-machine env last.
export PATH="$HOME/flutter/bin:$PATH"
[ -f "$HOME/.local/share/swiftly/env.sh" ] && . "$HOME/.local/share/swiftly/env.sh"
[ -f ~/.profile ] && . ~/.profile
