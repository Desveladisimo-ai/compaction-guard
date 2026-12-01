# Plugin scope research: one plugin or several, and what the popular ones look like

Researched 2026-12-01 against Claude Code 2.1.331. Purpose: decide where agent-spend controls belong (see [agent-spend-analysis.md](agent-spend-analysis.md)) and record the evidence so it is not gathered twice. Stars and install counts are third-party snapshots on the dates given; they measure attention, not quality.

## 1. What Anthropic says

| Statement | Source |
|---|---|
| A plugin is "a directory of skills, agents, hooks, MCP servers, or other components that Claude Code installs and loads as one unit". Use one "when you want several skills, subagents, hooks, or MCP servers packaged as one unit". | Plugins overview |
| Every enabled plugin adds the names and descriptions of its skills, agents and commands to the context of every session, "whether or not the plugin gets used". Hooks are "harness-only: no model context cost". MCP tool schemas are resolved at runtime. | Measure plugin cost and usage (`claude plugin details`) |
| To lower the always-on figure: "Shorten skill and agent descriptions" and "Split a large plugin so users install only the components they need". | Same page |
| Plugins in the official marketplace show a "Context cost" in `/plugin`; a figure of 2,000 tokens or more is highlighted. | Same page |
| A plugin cannot set the main status line, and its `settings` block applies only `agent` and `subagentStatusLine` (recorded in [design.md](design.md)). So a plugin cannot flip `idleCompaction`, `autoCompactEnabled` or `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` on its own. | Plugin reference (S8) |
| Cost controls Anthropic offers are mostly reporting (`/usage`, status line cost) and organization limits (seat allowance, usage-credit limits, Console workspace limits, gateway caps). For one person's interactive session there is `--max-budget-usd` and no in-session cap. | Manage costs page |
| The same page lists what spends tokens while you are away or without a prompt: idle compaction, session recap, prompt suggestions, scheduled tasks, goal check-ins, cross-session messages, background command check-ins, subagents, agent teammates (agent teams use about 7x more tokens in plan mode). Each has an off switch, found in different places. | "Background token usage" and "Why usage climbs" |
| A `PreToolUse` `deny` reason is shown to the model; `ask` shows its reason to the user in the permission prompt. | Hooks reference |

The docs state no motive for any default. Public text should not either; the repo's [sources](sources.md) already says why-claims are not verified.

## 2. How the popular ones are built (repository trees read 2026-12-01)

| Project | Stars | Shape | Notes |
|---|---|---|---|
| obra/superpowers | 331k | 1 plugin, 15 skills, 1 hooks file | About 1.0M installs on the official marketplace (third-party, 2026-11-21). One methodology. |
| frontend-design (official) | n/a | 1 plugin, 1 skill | About 1.13M installs, the most installed. |
| thedotmack/claude-mem | 121k | 3 plugins, 47 skills, 12 hooks files, 4 MCP configs | One theme: memory across sessions. |
| mksglu/context-mode | 35k | 2 plugins, 13 skills, 5 hooks files | One theme: keep tool output out of context. |
| jarrodwatts/claude-hud | 29k | 1 plugin, 1 skill | One theme: show what is happening (context, tools, agents). |
| OthmanAdi/planning-with-files | 28k | 1 plugin, 18 skills, 17 commands, 6 hooks files | One theme: file-based planning. |
| ccusage | 20k | CLI, not a plugin | Reports cost; does not control it. |
| Dicklesworthstone/destructive_command_guard | 6k | one Rust hook binary | One theme: block destructive commands. |
| parcadei/Continuous-Claude-v3 | 4k | 1 plugin, 160 skills, 33 agents | Closest to this plugin's handoff idea; a framework, not key in hand. |
| karanb192/claude-code-hooks | 590 | 22 plugins, one per hook, plus a `guard-pack` that bundles seven guards into one process | README: "Do not install the pack alongside its individual guards." Reason given for the pack: one start-up (about 35 ms) per tool call instead of seven. |
| wshobson/agents | 43k | 91 plugins, 185 skills, 199 agents | A catalog; granularity is the point. |
| anthropics/claude-plugins-official | 49k | 57 plugins | Many small plugins. |

Reading the table: size does not predict popularity. The two largest installs are one skill and one 15-skill methodology. What the popular ones share is one clear promise per plugin. Big plugins exist where the theme is wide (memory, planning, workflow); granular catalogs exist where the author is a curator.

## 3. Cost and guard tools that exist

Spend-control repositories found (GitHub search, 2026-12-01): `subagent-budget` (0 stars, hard per-agent caps through a hook on the Agent tool), `claude-cost-control` (1), `claude-budget-guard` (1), `SpendGuard` (1), `burnstop` (11, caps a session in tokens or dollars), `stingy` (5), `claude-code-guardrails` (28), and in karanb192's catalog `subagent-spawn-cap`, `cache-tax` and `context-hogs`. None has more than 28 stars except ccusage (reporting only). Handoff and pre-compaction tools found: three repositories with 0 stars; Continuous-Claude-v3 (4k) is the large one. HOL Guard (pauses risky actions for approval, free core, paid team tiers) is listed in third-party roundups without a published install count.

So: attention goes to safety guards and visibility (6k and 29k stars) more than to spend caps; spend control is open ground with no established default.

## 4. Design rules taken from this

1. One plugin per promise, not per feature. The promise here: you decide what is lost, spent or changed; the tool does not act on you without warning.
2. Hooks are free of context cost, skills are not. Add hooks freely when each is narrow; keep skills few and their descriptions short. This plugin's measured footprint on 0.1.8 is about 167 tokens per session (two skills).
3. Scope every hook matcher as narrowly as it can be (the `Agent` tool only, not every tool call): each hook is a process per matching call.
4. Everything that blocks or asks is opt-in or has a documented off switch, and fails open (ADR 0007).
5. Out-of-the-box means hooks, because a plugin cannot change settings. Controls that live in settings (nesting depth, `idleCompaction`) are offered once by a skill, with the user's yes, as the status-line gauge already is.
6. For a default the user sees, use `ask`, not `deny`: the reason of an `ask` reaches the user, the reason of a `deny` reaches only the model. Not yet run here; check when building.
7. Do not ship a pack and its parts as two install paths that conflict.

## 5. Open items for the decision

- Name: `compaction-guard` is specific and already published in two articles. A rename changes the install id (`<name>@<marketplace>`) and breaks existing installs unless handled as the marketplace docs describe.
- Evidence of demand for spend control: none measured here beyond the star counts above.
- Whether the plugin's description can state the wider promise without overclaiming what 0.1.x does.

## 6. Sources

- Plugins overview: https://code.claude.com/docs/en/plugins
- Measure plugin cost and usage: https://code.claude.com/docs/en/plugins/measure
- Create a marketplace: https://code.claude.com/docs/en/plugin-marketplaces
- Manage costs effectively: https://code.claude.com/docs/en/costs
- Sub-agents (nesting, concurrency): https://code.claude.com/docs/en/sub-agents
- Hooks reference: https://code.claude.com/docs/en/hooks
- GitHub repository API and trees, read 2026-12-01
- Install counts (third party, Anthropic marketplace figures of 2026-11-21 and 2026-11-25): https://dev.to/kargatharaaakash/the-10-most-installed-claude-code-plugins-and-the-catch-with-each-one-2pn4 and https://www.ayautomate.com/blog/best-claude-code-plugins
- karanb192/claude-code-hooks README: https://github.com/karanb192/claude-code-hooks
