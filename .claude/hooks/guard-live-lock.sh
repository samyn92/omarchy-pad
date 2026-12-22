#!/bin/bash
# PreToolUse guard for Bash: refuses to lock the live session. A lock test there
# leaves the user at a lock screen, often with no keyboard attached, and wrong
# test passwords count against the real account (faillock).
#
# Only a command being run is refused, not its name in a search, a path to read
# or a commit message. lock/tests/try passes: it locks a nested Hyprland through
# its own harness. So does omarchy-pad-lock-at-start with OMARCHY_PAD_LOCK_IPC
# set, which is how the nested test keeps it away from the real shell. This
# catches slips; a script that locks from the inside gets past it.

command=$(jq -r '.tool_input.command // empty')
[[ $command == *lock* || $command == *omarchy-pad-power* ]] || exit 0

nl=$'\n'
quote="[\"']?"
word="[^[:space:];|&]+"
# Where a command starts: the beginning, or after a separator, then any
# variables and wrappers in front of it.
start="(^|[;&|({\`$nl])[[:space:]]*"
assign="[A-Za-z_][A-Za-z0-9_]*=[^[:space:];|&]*[[:space:]]+"
wrapper="(sudo|exec|env|command|nohup|setsid|time|then|do|else|if|!)([[:space:]]+-$word)*[[:space:]]+"
timed="(timeout|sleep)([[:space:]]+-$word)*[[:space:]]+[0-9.]+[smh]?[[:space:]]+"
shell="(bash|sh)[[:space:]]+(-[a-z]*c[[:space:]]+$quote)?"
dispatch="hyprctl[[:space:]]+dispatch[[:space:]]+exec[[:space:]]+(--[[:space:]]+)?$quote"
prefix="$start($assign|$wrapper|$timed|$shell|$dispatch)*$quote([^[:space:];|&\"']*/)?"
end="([[:space:];|&)\"'\`]|$)"

locks="(omarchy-system-lock|omarchy-system-sleep-lock|hyprlock|swaylock"
locks+="|omarchy[[:space:]]+system[[:space:]]+lock"
locks+="|omarchy-shell[[:space:]]+lock[[:space:]]+lock"
locks+="|loginctl[[:space:]]+lock-sessions?"
locks+="|omarchy-pad-power[[:space:]]+(press|release|sleep|sleep-later)"
locks+="|(qs|quickshell)[[:space:]][^;|&]*[[:space:]]call[[:space:]]+lock[[:space:]]+lock)"

if [[ $command =~ $prefix$locks$end ]] ||
  [[ $command =~ ${prefix}omarchy-pad-lock-at-start$end && $command != *OMARCHY_PAD_LOCK_IPC=* ]]; then
  cat >&2 <<'MSG'
Blocked: this locks the live session, which can leave the user stuck at the lock
screen with no keyboard. Try the lock in a nested Hyprland instead
(lock/tests/try, password "test"), or ask the user to lock it themselves.
MSG
  exit 2
fi
exit 0
