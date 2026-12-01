# Agent spend and control: analysis, verified facts, open decision

Written 2026-11-30 against Claude Code 2.1.331. Purpose: record the evaluation of controlling subagent spend, so it is not done a second time. Nothing here is implemented. The scope decision (this plugin or another) is open; see the end.

## 1. Why this was looked at

A long session delegated reading work to subagents, 13 launches in four waves, with about 3.5 million subagent tokens reported in the agents' completion notices. Some of those agents started helpers of their own, which nobody had asked for and nobody was told about. Meanwhile this plugin's context gauge read 10 to 20 percent, which was true for the main conversation and said nothing about the spend elsewhere. The gap is the subject: the user had no warning and no running total, and no setting limited the spend.

### The numbers

Tokens as each agent's completion notice reported them (the `subagent_tokens` value):

| Wave | Purpose | Agents launched | Tokens reported |
|---|---|---|---|
| 1 | Verify flagged rows of a first comparison | 3 | 509,504 |
| 2 | Build a second, client-specific comparison | 4 | 1,266,248 |
| 3 | A register of a product's own statements, plus cleanup of two reports | 4 | 1,147,800 |
| 4 | Second cleanup pass over the two reports | 2 | 540,433 |
| Total | | 13 | 3,463,985 |

What these numbers leave out, and what follows:

- They exclude the helpers. The two wave-4 agents each split their rows and started helpers of their own, at least eight reported by the parents, and several more transcripts were seen. Their tokens were never reported to the session. The true total is higher by an amount nobody measured.
- The main conversation, which is all that this plugin's gauge reads, stood at about 200,000 tokens, 20 percent of a 1,000,000-token window. The subagents had used more than three times the whole window while the gauge read 10 to 20 percent. Nothing on screen showed the other number.
- The maintainer reports the bill at about 100 USD for the period and estimates that it could as easily have been 1,000 USD, because nothing limited how many agents ran, how deep they nested, or how much they spent, and nothing warned before any launch. These dollar figures are the maintainer's, not measured here, and this document does not convert tokens to dollars.
- The controls that were absent: an estimate before launching, a brief that forbids helpers, and a nesting depth below the default of three.

## 2. What Claude Code already provides (verified)

| Fact | Evidence |
|---|---|
| A subagent can spawn subagents, up to three layers below the main conversation by default. `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` sets the limit; `1` turns nesting off. | Sub-agents page, "Nesting". Read 2026-11-30. The variable was not run (testing it needs a launch past a brief gate). |
| At most 20 subagents run at once by default; `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` changes it. No limit on the total over a session. | Same page, "Concurrency limit". |
| No documented token or spend cap for subagents. `maxTurns` limits one subagent's turns. | Same page, "Budget and token limits". |
| `claude -p --output-format json` reports `subagent_stats` (spawned, `max_depth`, `spawned_by_subagents`, refusals by depth, concurrency and budget). | Observed in two scratch runs. |
| The status line input has `cost.total_cost_usd`, "all API calls in the current session", and no field about subagents or agents (`agent.name` is only for `--agent` sessions). | Status line page; in the `-p` result, `modelUsage` included the subagent's tokens. A live status line was not run. |

## 3. What a hook can see (verified by two scratch runs, Haiku, about 0.017 USD)

- `PreToolUse` for the `Agent` tool in the main session has `tool_input.prompt`, `description`, `subagent_type`, and no `agent_id`.
- A `PreToolUse` event for a tool called inside a subagent (a Bash call) carries `agent_id` and `agent_type`. So an `Agent` call that carries `agent_id` was made from inside a subagent. A nested `Agent` call itself was not produced: the subagent obeyed a `NO SUB-AGENTS` line in its brief and refused.
- `SubagentStart` carries `agent_id` and `agent_type`. `SubagentStop` carries those plus `agent_transcript_path` and `last_assistant_message`. Neither carries token counts.
- `PostToolUse` for a background `Agent` launch carries only `status: async_launched`, the agent id and an output file: no totals. The docs say a foreground launch returns `totalTokens`, `totalDurationMs`, `totalToolUseCount` and `usage`, and that `totalTokens` is the final request only, not the whole run (not observed).
- Token totals can be computed from `agent_transcript_path`: sum `usage` over assistant messages, one per unique message id (the file repeats a message once per content block). For the probe agent: 2 input, 20,103 cache creation, 0 cache read, 777 output.
- The `-p` completion notice had no token figures. The figures in the original report came from an interactive session; not reproduced.
- The docs say a `PreToolUse` `deny` reason is shown to the model, not to the user. In the user's own test the harness printed the hook's message in the transcript. What an interactive session shows was not checked here.

## 4. A gate without `jq` (tested)

A script that denies an `Agent` launch unless the prompt has a line that is exactly `NO SUB-AGENTS` and a line starting `ESTIMATE:` can be written with `sed -E` and `grep -E`:

```sh
IN=$(cat | tr -d '\n')
P=$(printf '%s' "$IN" | sed -En 's/.*"prompt" *: *"(([^"\\]|\\.)*)".*/\1/p' | head -n 1)
has() { printf '%s' "$P" | grep -Eq "(^|\\\\n)$1(\\\\r)?(\\\\n|\$)"; }
```

Nine synthetic cases under `sh`, `dash` and `bash` on macOS: eight right (both lines, first line only, CRLF, escaped quotes, key order swapped, phrase only inside a sentence, only one line, phrase only in `description`), one wrong: a prompt that contains a literal backslash followed by `n` is wrongly allowed, which is harmless for a reminder. Notes: the first draft used `\|` in a basic expression and failed on macOS `sed`; `sed -E` is outside the tool list in ADR 0004 and would need a line there. The check proves the lines exist, not that the estimate is honest or was shown to the user, and it cannot see helpers a subagent starts for itself.

## 5. The six proposals and the verdict

| # | Proposal | Verdict | Reason |
|---|---|---|---|
| 1 | Agent launch gate (required lines, no `jq`) | Implement, off by default | Small; changes tool-call behaviour, so opt-in, listed under "what runs on your machine", with an ADR. |
| 2 | Per-session agent ledger | Implement in part | Build from `SubagentStop` and the subagent transcript, not from `PostToolUse`. Per session, cleaned up like other state. |
| 3 | Status line segment for agents and tokens | Do not implement | `cost.total_cost_usd` probably already includes subagents and the status line input has no agent data. |
| 4 | Soft budget on cumulative subagent tokens | Only after 2, opt-in | A cap needs a trustworthy total, and a denial must say how to raise it. |
| 5 | Block nested launches by hook | Do not implement | The built-in depth setting does it mechanically. Document it instead. |
| 6 | Spend line in the handoff | Only after 2 | Cheap once the ledger exists. |

Standing advice that needs no code: set `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` to `1` in the `env` block of the user's settings when nesting is not wanted.

Cost of proposals 1 and 2: two scripts, two `hooks.json` entries, tests including hostile input and Git Bash, README and ADR text, a version bump and a CHANGELOG entry; about one working session.

## 6. Open decision: where this belongs

Not decided. The user's framing is that a plugin should centralize related functionality, not one plugin per feature, and that the common thread of this plugin is stopping waste and loss and keeping the person in control of when and what happens. Under that framing the compaction guard (stop loss), the agent gate and ledger (stop waste) and the budget (keep control) belong together. The counter-argument is naming and scope: the plugin is called compaction-guard and its descriptions say so, and every hook added raises what a user must read before trusting it. Settle it before building; an ADR records the answer.

## 7. How to redo or refresh this

1. Re-read the sub-agents page (Nesting, Concurrency, Budget) and the hooks reference (`SubagentStart`, `SubagentStop`, `PostToolUse`, `PreToolUse` payloads) for changes.
2. Re-run the probe: `claude -p --model haiku --settings <file with logging hooks> --allowedTools Agent --max-budget-usd 0.50 --output-format json`, with a scratch hook that appends its stdin to a file; keep any user-level gate in force, and read nothing past the log. About 0.01 USD per run.
3. Compare the logged payloads with section 3 and the transcript sums with section 3's figures.
