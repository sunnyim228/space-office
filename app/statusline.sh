#!/bin/sh
# Space Office status line for Claude Code — saves rate_limits (5h / 7d %, reset time) to a local file
# and prints one short status line. Values are only what Claude Code provides (subscription plans).
D="${SPACE_OFFICE_HOME:-$HOME/.space-office}"
mkdir -p "$D/usage" 2>/dev/null
IN=$(cat 2>/dev/null)
ex() { printf '%s' "$IN" | /usr/bin/plutil -extract "$1" raw -o - - 2>/dev/null; }
num() { case "$1" in ''|*[!0-9.]*) echo null;; *) echo "$1";; esac; }
H5=$(num "$(ex rate_limits.five_hour.used_percentage)"); R5=$(num "$(ex rate_limits.five_hour.resets_at)")
WK=$(num "$(ex rate_limits.seven_day.used_percentage)"); RW=$(num "$(ex rate_limits.seven_day.resets_at)")
printf '{"h5":%s,"r5":%s,"wk":%s,"rw":%s,"t":%s}' "$H5" "$R5" "$WK" "$RW" "$(date +%s)" > "$D/usage/claude.json.tmp" 2>/dev/null && mv "$D/usage/claude.json.tmp" "$D/usage/claude.json" 2>/dev/null
if [ "$H5" = null ]; then printf '🪐 Space Office'; else printf '🪐 5h %s%%' "${H5%.*}"; fi
exit 0
