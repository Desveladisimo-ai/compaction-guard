#!/bin/sh
# PreToolUse hook on the Agent tool. Agents spend tokens of their own that the context
# gauge never shows, and an agent can start agents of its own. This hook counts the launches
# in the session and asks YOU, in the permission prompt, before launch number N+1, 2N+1 and
# so on (default N=5), and before any launch made from inside another agent. It never
# denies by itself: an ask is shown to the user, a deny only to the model.
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"
# Fail open: any unexpected error ends as "allowed" (no output, status 0).
trap 'exit 0' EXIT
INPUT=$(cat | tr -d '\n')

ask_after=$(num_or "${COMPACTION_GUARD_AGENTS_ASK_AFTER:-}" 5 0)
nested_mode="${COMPACTION_GUARD_AGENTS_NESTED:-ask}"
[ "$ask_after" -eq 0 ] && [ "$nested_mode" != "ask" ] && exit 0

sid=$(safe_id "$(printf '%s' "$INPUT" | json_str session_id)")
[ -n "$sid" ] || { log_line "agent-guard: allowed, session unknown"; exit 0; }
agent_id=$(printf '%s' "$INPUT" | json_str agent_id)

mkdir -p "$STATE_DIR" 2>/dev/null
f="$STATE_DIR/$sid.agents"
# A link or pipe in place of the counter is never followed: the launch is simply allowed.
if [ -e "$f" ] || [ -L "$f" ]; then regular_file "$f" || { log_line "agent-guard: allowed, $f is not a plain file"; exit 0; }; fi
# One line per launch attempt; an append of one short line is not torn by parallel launches.
if [ -n "$agent_id" ]; then echo n >> "$f" 2>/dev/null; else echo m >> "$f" 2>/dev/null; fi
# Counters of sessions that ended days ago are not kept.
find "$STATE_DIR" -maxdepth 1 -name '*.agents' -mtime +2 -exec rm -f {} + 2>/dev/null

total=$(wc -l < "$f" 2>/dev/null | tr -d ' ')
nested=$(grep -c '^n' "$f" 2>/dev/null)
total=$(num_or "$total" 0 0); nested=$(num_or "$nested" 0 0)

reason=""
if [ -n "$agent_id" ] && [ "$nested_mode" = "ask" ]; then
  reason="An agent is about to start an agent of its own (launch $total in this session, $nested of them started by agents). Each agent spends tokens that the context gauge does not show. Allow only if you want that. To stop these questions set COMPACTION_GUARD_AGENTS_NESTED=allow."
elif [ "$ask_after" -gt 0 ] && [ "$total" -gt "$ask_after" ] && [ $(( (total - 1) % ask_after )) -eq 0 ]; then
  reason="This is agent launch $total in this session ($nested started by agents). Each agent spends tokens of its own, which the context gauge does not show. Allow to continue; you are asked again at launch $(( total + ask_after )). To change this set COMPACTION_GUARD_AGENTS_ASK_AFTER, or 0 to turn it off."
fi
[ -n "$reason" ] || exit 0

log_line "agent-guard: asked before launch $total ($nested nested, session $sid)"
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"Compaction Guard: %s"}}\n' "$reason"
exit 0
