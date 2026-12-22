#!/bin/bash
# Two-line status line
#   line 1:  <context bar> <pct>  5h <pct>  7d <pct>            <session> · <dir>
#   line 2:  ⎇ <git branch>
export LC_ALL=C.UTF-8
input=$(cat)

j() { echo "$input" | jq -r "$1 // empty" 2>/dev/null; }

cwd=$(j '.workspace.current_dir'); [ -z "$cwd" ] && cwd=$(j '.cwd')
session=$(j '.session_name'); [ -z "$session" ] && session=$(j '.session_id' | cut -c1-8)
ctx=$(j '.context_window.used_percentage')
h5=$(j '.rate_limits.five_hour.used_percentage')
d7=$(j '.rate_limits.seven_day.used_percentage')

# colors
RST=$'\033[0m'; DIM=$'\033[38;5;242m'; GRN=$'\033[38;5;77m'; YEL=$'\033[38;5;220m'
RED=$'\033[38;5;203m'; BLU=$'\033[38;5;75m'; MAG=$'\033[38;5;176m'; TXT=$'\033[38;5;252m'

# integer percent or "--"
ipct() { [ -n "$1" ] && printf '%.0f' "$1" 2>/dev/null || printf -- '--'; }
# color by severity
sev() { case "$1" in --) printf '%s' "$DIM";; *) if [ "$1" -ge 90 ]; then printf '%s' "$RED"; elif [ "$1" -ge 70 ]; then printf '%s' "$YEL"; else printf '%s' "$GRN"; fi;; esac; }

ctx_i=$(ipct "$ctx"); h5_i=$(ipct "$h5"); d7_i=$(ipct "$d7")

# context bar (10 cells, green filled / dim empty)
# 10 cells x 8 sub-steps (partial-block glyphs) = 80 steps; any non-zero usage shows at least 1/8
units=0
if [ "$ctx_i" != "--" ]; then
  units=$(( (ctx_i * 80 + 50) / 100 ))
  [ "$ctx_i" -gt 0 ] && [ "$units" -lt 1 ] && units=1
  [ "$units" -gt 80 ] && units=80
fi
full=$(( units / 8 )); part=$(( units % 8 ))
partial=("" "▏" "▎" "▍" "▌" "▋" "▊" "▉")
bar_on=""; bar_off=""
for ((i = 0; i < full; i++)); do bar_on+="█"; done
[ "$part" -gt 0 ] && bar_on+="${partial[$part]}"
empty=$(( 10 - full - (part > 0 ? 1 : 0) ))
for ((i = 0; i < empty; i++)); do bar_off+="░"; done
ctx_txt="$ctx_i"; [ "$ctx_i" != "--" ] && ctx_txt+="%"
h5_txt="$h5_i";   [ "$h5_i" != "--" ]  && h5_txt+="%"
d7_txt="$d7_i";   [ "$d7_i" != "--" ]  && d7_txt+="%"

# ---- line 1 left ----
# one connected background box behind the three segments
BG=$'\033[48;5;238m'; LBL=$'\033[38;5;153m'; EMP=$'\033[38;5;245m'; NA=$'\033[38;5;250m'
sev() { case "$1" in --) printf '%s' "$NA";; *) if [ "$1" -ge 90 ]; then printf '%s' "$RED"; elif [ "$1" -ge 70 ]; then printf '%s' "$YEL"; else printf '%s' "$GRN"; fi;; esac; }
left="${BG} ${GRN}${bar_on}${EMP}${bar_off} $(sev "$ctx_i")${ctx_txt}"
left+="  ${LBL}5h $(sev "$h5_i")${h5_txt}"
left+="  ${LBL}7d $(sev "$d7_i")${d7_txt} ${RST}"
left_plain=" xxxxxxxxxx ${ctx_txt}  5h ${h5_txt}  7d ${d7_txt} "

# active model, as plain text beside the box
model=$(j '.model.display_name'); [ -z "$model" ] && model=$(j '.model.id')
effort=$(j '.effort.level // empty')   # absent on models without effort levels
[ -n "$model" ] && [ -n "$effort" ] && model+=" · ${effort}"
if [ -n "$model" ]; then
  left+=" ${MAG}${model}${RST}"; left_plain+=" ${model}"
fi

# ---- line 1 right ----
dir="$cwd"; [ "${cwd#"$HOME"}" != "$cwd" ] && dir="~${cwd#"$HOME"}"
right=""; right_plain=""
if [ -n "$session" ]; then
  right+="${MAG}${session}${RST} ${DIM}·${RST} "; right_plain+="${session} · "
fi
right+="${BLU}${dir}${RST}"; right_plain+="${dir}"

# terminal width (no tty on stdin, so ask the controlling terminal)
cols=${COLUMNS:-$( { stty size </dev/tty | cut -d' ' -f2; } 2>/dev/null )}
[[ "$cols" =~ ^[0-9]+$ ]] || cols=120
cols=$(( cols - 4 ))   # margin for the UI's own padding

pad=$(( cols - ${#left_plain} - ${#right_plain} ))
if [ "$pad" -lt 2 ]; then
  printf '%s\n' "$left"       # too narrow: drop the right side
else
  printf '%s%*s%s\n' "$left" "$pad" "" "$right"
fi

# ---- line 2: git branch ----
if [ -n "$cwd" ] && git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  br=$(git -C "$cwd" branch --show-current 2>/dev/null)
  [ -z "$br" ] && br="detached@$(git -C "$cwd" rev-parse --short HEAD 2>/dev/null)"
  dirty=""
  [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null | head -1)" ] && dirty=" ${YEL}●${RST}"
  # open PR for this branch: read from a cache, refresh in the background when older than 60s
  pr=""
  if command -v gh >/dev/null 2>&1 && [ -n "$br" ] && [[ "$br" != detached@* ]]; then
    cdir="${XDG_CACHE_HOME:-$HOME/.cache}/claude-statusline"; mkdir -p "$cdir"
    root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
    cf="$cdir/$(printf '%s|%s' "$root" "$br" | md5sum | cut -c1-16)"
    if [ ! -f "$cf" ] || [ $(( $(date +%s) - $(stat -c %Y "$cf") )) -gt 60 ]; then
      touch "$cf"   # claim the refresh so concurrent renders don't pile up
      ( cd "$cwd" && timeout 10 gh pr view --json number,state,isDraft \
          -q '"#\(.number) \(if .isDraft then "draft" else (.state | ascii_downcase) end)"' \
          >"$cf.tmp" 2>/dev/null; mv -f "$cf.tmp" "$cf" ) >/dev/null 2>&1 &
    fi
    pr=$(cat "$cf" 2>/dev/null)
  fi
  prtxt=""
  [ -n "$pr" ] && prtxt="  ${DIM}·${RST} ${BLU}PR ${pr}${RST}"
  printf '%s⎇ %s%s%s%s\n' "$GRN" "$br" "$RST" "$dirty" "$prtxt"
fi
