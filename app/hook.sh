#!/bin/sh
# Space Office hook — records per-session agent state & local work stats (0 tokens).
# Supports: claude, agy (Antigravity), gemini (Gemini CLI), codex (Codex CLI).
# Never blocks: always exits 0 (prints '{}' for Antigravity & Gemini CLI JSON hooks).
# usage: hook.sh <claude|agy|gemini|codex> <start|work|tool|ask|done|off> [json-arg]
A="$1"; E="$2"
done_exit() {
  case "$A" in
    gemini|agy) printf '{}';;
  esac
  exit 0
}
[ -z "$A" ] || [ -z "$E" ] && done_exit

D="${SPACE_OFFICE_HOME:-$HOME/.space-office}"
mkdir -p "$D/agents" 2>/dev/null || done_exit
if [ -n "$3" ]; then IN="$3"; else IN=$(cat 2>/dev/null); fi
NOW=$(date +%s)

ex() { printf '%s' "$IN" | /usr/bin/plutil -extract "$1" raw -o - - 2>/dev/null; }
fex() { /usr/bin/plutil -extract "$1" raw -o - "$F" 2>/dev/null; }
fnum() { V=$(fex "$1"); case "$V" in ''|*[!0-9]*) echo 0;; *) echo "$V";; esac; }
clean() { printf '%s' "$1" | tr '\n\r\t"\\' '     ' | cut -c1-120; }

# Ignore non-actionable idle notifications so they don't falsely trigger "ask"
if [ "$E" = ask ]; then
  NTYPE=$(ex notification_type)
  [ "$NTYPE" = idle_prompt ] && done_exit
fi

SID=$(ex session_id)
[ -z "$SID" ] && SID=$(ex conversationId)
[ -z "$SID" ] && SID=$(ex thread-id)
SID=$(printf '%s' "$SID" | tr -cd 'A-Za-z0-9_-' | cut -c1-12)

if [ -n "$SID" ]; then
  F="$D/agents/${A}__${SID}.json"
  rm -f "$D/agents/$A.json" 2>/dev/null
else
  F="$D/agents/$A.json"
fi

PREV_ST=$(fex state)
ON=$(fnum on)
WORK_AT=$(fnum work_at)
WORK_SEC=$(fnum work_sec)
DONE_CNT=$(fnum done_cnt)
TOOL_CNT=$(fnum tool_cnt)
TASK=$(fex task)
CWD=$(fex cwd)
ASK=$(fex ask)
LAST_TOOL=$(fex last_tool)
TOOL_LOG=$(fex tool_log)

NEW_CWD=$(ex cwd)
[ -z "$NEW_CWD" ] && NEW_CWD=$(ex workspacePaths.0)
[ -n "$NEW_CWD" ] && CWD="$NEW_CWD"
PROJ=""
[ -n "$CWD" ] && PROJ=$(basename "$CWD")

acc_work() {
  if [ "$PREV_ST" = work ] && [ "$WORK_AT" -gt 0 ] && [ "$NOW" -gt "$WORK_AT" ]; then
    DELTA=$((NOW - WORK_AT))
    [ "$DELTA" -gt 14400 ] && DELTA=0
    WORK_SEC=$((WORK_SEC + DELTA))
  fi
  WORK_AT=0
}

case "$E" in
  start)
    ST=idle; ON=$NOW; WORK_AT=0; ASK="";;
  work)
    ST=work; [ "$ON" = 0 ] && ON=$NOW; [ "$WORK_AT" = 0 ] && WORK_AT=$NOW; ASK=""
    P=$(ex prompt); [ -z "$P" ] && P=$(ex user_prompt); [ -z "$P" ] && P=$(ex lastUserInput)
    [ -n "$P" ] && TASK=$(clean "$P");;
  tool)
    ST=work; [ "$ON" = 0 ] && ON=$NOW; [ "$WORK_AT" = 0 ] && WORK_AT=$NOW; ASK=""
    TOOL_CNT=$((TOOL_CNT + 1))
    TN=$(ex tool_name); [ -z "$TN" ] && TN=$(ex toolCall.name)
    if [ -n "$TN" ]; then
      LAST_TOOL=$(clean "$TN")
      if [ -n "$TOOL_LOG" ]; then
        TOOL_LOG=$(printf '%s|%s' "$LAST_TOOL" "$TOOL_LOG" | cut -d'|' -f1-5)
      else
        TOOL_LOG="$LAST_TOOL"
      fi
    fi;;
  ask)
    acc_work
    ST=ask; [ "$ON" = 0 ] && ON=$NOW
    TN=$(ex tool_name); [ -z "$TN" ] && TN=$(ex toolCall.name)
    MSG=$(ex message)
    [ -n "$TN" ] && LAST_TOOL=$(clean "$TN")
    if [ -n "$TN" ]; then ASK="${TN} 승인 필요"
    elif [ -n "$MSG" ]; then ASK=$(clean "$MSG")
    else ASK="확인이 필요해요"; fi;;
  done)
    acc_work
    ST=done; [ "$ON" = 0 ] && ON=$NOW; ASK=""
    DONE_CNT=$((DONE_CNT + 1));;
  off)
    acc_work
    ST=off; ON=0; ASK="";;
  *)
    done_exit;;
esac

TASK=$(clean "$TASK")
CWD=$(printf '%s' "$CWD" | tr '\n\r\t"\\' '     ')
PROJ=$(clean "$PROJ")
ASK=$(clean "$ASK")
LAST_TOOL=$(clean "$LAST_TOOL")
TOOL_LOG=$(clean "$TOOL_LOG")

TMP="$F.tmp.$$"
printf '{"tool":"%s","sid":"%s","state":"%s","t":%s,"on":%s,"work_at":%s,"work_sec":%s,"done_cnt":%s,"tool_cnt":%s,"cwd":"%s","project":"%s","task":"%s","ask":"%s","last_tool":"%s","tool_log":"%s"}' \
  "$A" "$SID" "$ST" "$NOW" "$ON" "$WORK_AT" "$WORK_SEC" "$DONE_CNT" "$TOOL_CNT" "$CWD" "$PROJ" "$TASK" "$ASK" "$LAST_TOOL" "$TOOL_LOG" > "$TMP" 2>/dev/null \
  && mv "$TMP" "$F" 2>/dev/null || rm -f "$TMP" 2>/dev/null
done_exit
