#!/bin/sh
# Space Office hook — records an agent's state to a tiny local file.
# Never prints, never blocks: always exits 0 (the agent keeps working even if Space Office is off).
# usage: hook.sh <agent-id> <start|work|done|off>
A="$1"; E="$2"
D="${SPACE_OFFICE_HOME:-$HOME/.space-office}"
mkdir -p "$D/agents" 2>/dev/null || exit 0
IN=$(cat 2>/dev/null)
NOW=$(date +%s)
F="$D/agents/$A.json"
ON=$(/usr/bin/plutil -extract on raw -o - "$F" 2>/dev/null); case "$ON" in ''|*[!0-9]*) ON=0;; esac
TASK=$(/usr/bin/plutil -extract task raw -o - "$F" 2>/dev/null)
case "$E" in
  start) ST=idle; ON=$NOW; TASK="";;
  work)  ST=work; [ "$ON" = 0 ] && ON=$NOW
         P=$(printf '%s' "$IN" | /usr/bin/plutil -extract prompt raw -o - - 2>/dev/null | tr '\n\r\t"\\' '     ' | cut -c1-90)
         [ -n "$P" ] && TASK="$P";;
  done)  ST=done; [ "$ON" = 0 ] && ON=$NOW;;
  off)   ST=off; ON=0;;
  *)     exit 0;;
esac
TASK=$(printf '%s' "$TASK" | tr '"\\' '  ')
printf '{"state":"%s","t":%s,"on":%s,"task":"%s"}' "$ST" "$NOW" "$ON" "$TASK" > "$F.tmp" 2>/dev/null && mv "$F.tmp" "$F" 2>/dev/null
exit 0
