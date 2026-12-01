# 0014: One plugin, one promise

- Status: Accepted
- Date: 2026-12-01

## Context
The plugin started as a guard against compaction nobody chose. The same pattern appears elsewhere: Claude Code acts, or spends, without a warning, and the switch that stops it is in a place few people look (Anthropic's own cost page lists idle compaction, session recap, prompt suggestions, scheduled tasks, goal check-ins and agents among the things that spend tokens without a prompt). The question was whether such controls belong in this plugin or in others. Evidence is in [plugin-scope-research.md](../plugin-scope-research.md) and [agent-spend-analysis.md](../agent-spend-analysis.md): Anthropic's documentation counts the cost of a plugin in skills, agents and commands (every description is in every session) and not in hooks; the most installed plugins have one promise each, from one skill to one 15-skill methodology; a plugin cannot change settings, only hook, warn, ask and inject context.

## Decision
- One plugin, one promise: nothing is lost, spent or changed without your say. Controls that serve it live here; unrelated features do not.
- Hooks first. A skill is added only when something has to run on request, and its description stays short; the always-on cost is checked with `claude plugin details` before each release.
- Each hook's matcher is as narrow as it can be.
- The default is the setting most people would choose: a warning or a question, never a block that cannot be turned off. Anything that can stop work has an off switch and fails open ([0007](0007-fail-open.md)).
- Controls that live in the user's settings (nesting depth, `idleCompaction`) are offered once by a skill, with the user's yes, as the gauge is ([0009](0009-status-line-is-optional.md)).
- The name stays `compaction-guard` for now: renaming changes the install id and the two published articles use it. Revisit when the second kind of control has users.

## Consequences
- New controls have a place to go and a test to pass: does it serve the promise, is it a hook, does it ask before it blocks.
- The README and descriptions still lead with compaction until more than one kind of control has shipped.
- Every added hook raises what a user must read before trusting the plugin, so each is listed under "What runs on your machine".

## Evidence
`claude plugin details compaction-guard` on 0.1.8: two skills, three hooks, always-on about 167 tokens, hooks "harness-only: no model context cost". Popular plugin shapes: repository trees read 2026-12-01 (see the research document).
