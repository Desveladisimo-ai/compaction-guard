# 0015: Ask before agent launches

- Status: Accepted
- Date: 2026-12-01

## Context
In a long session 13 agents were launched in four waves, about 3.5 million tokens were reported by the agents, and some agents started helpers of their own that nobody had asked for and nobody was told about. The context gauge read 10 to 20 percent throughout, which was true for the main conversation and said nothing about the spend elsewhere. Claude Code lets a subagent spawn subagents up to three layers deep by default, runs up to 20 at once, and documents no token cap for them.

A hook can see the launches. In a `PreToolUse` hook on the `Agent` tool, an event from inside an agent carries `agent_id`; the main session's does not (observed). A `deny` reason reaches the model; an `ask` reason is shown to the user in the permission prompt (hooks reference).

## Decision
- `scripts/agent-guard.sh`, a `PreToolUse` hook with the matcher `Agent|Task`, appends one line per launch attempt to `state/<session>.agents` and counts them.
- It asks (`permissionDecision: ask`) before launch N+1, 2N+1 and so on, N being `COMPACTION_GUARD_AGENTS_ASK_AFTER` (default 5, 0 turns this off), and before every launch made from inside an agent, unless `COMPACTION_GUARD_AGENTS_NESTED=allow`.
- It never denies. The question carries the launch number, how many were started by agents, and the name of the setting to change.
- It fails open: no session id, a link or pipe in place of the counter, or any error means no output and success.
- Counter files older than 2 days are removed when a launch is counted.
- Not decided here: a token budget and a ledger of tokens per agent. Totals are readable from the agent's transcript after it stops, not from the launch; that is the next piece ([agent-spend-analysis.md](../agent-spend-analysis.md)).

## Consequences
- A launch count, not a token count: it warns about fan-out, not about one heavy agent. The question says so by naming tokens the gauge does not show.
- Counted attempts include launches the user then refuses; a model that retries after a refusal moves the count.
- Where nobody can answer a question (a `-p` run), Claude Code refuses the launch and the model sees the reason (observed).
- One more small private file, listed in the README.

## Evidence
Tests (section "agent-guard"): asks at launches 6 and 11 with the default, the step setting, 0 turning the count questions off, nested launches asking and passing with `allow`, a bad setting falling back, no session, garbage input, a link in place of the counter, JSON-safe reason, the hooks.json entry. A real `claude -p` run with the plugin loaded and the step set to 1: launch 1 ran, launch 2 was stopped with the question, `guard.log` and the counter agreed. The interactive prompt was driven through a pseudo-terminal (Python `pty`, Claude Code 2.1.331, step set to 1): at launch 2 the screen showed "Hook PreToolUse:Agent requires confirmation for this tool", the plugin's text, "[plugin:compaction-guard]" and "Do you want to proceed?" with three choices (Yes; Yes, and don't ask again for Agent commands in the folder; No). The "don't ask again" choice writes an allow rule for `Agent` into `.claude/settings.local.json`; a later `-p` run in that folder still got the question (`guard.log` shows launches 2 and 3 asked), so that rule does not silence it. The only ways to stop the questions are the two settings above.
