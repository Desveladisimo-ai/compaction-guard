# 0017: The user decides when to compact; the cost of waiting is stated

- Status: Accepted
- Date: 2026-12-15

## Context
Claude Code 2.1.334 (2026-12-01) lowered the default auto-compact window on most 1M models to about 400K: compaction runs near 367K instead of near 967K. Anthropic states the reason as cost: later requests are smaller, so long sessions use fewer tokens ([model configuration](https://code.claude.com/docs/en/model-config.md)). The change comes with a notice, a one-time prompt and `/autocompact`, so it is not the silent kind that idle compaction was ([timeline](../timeline.md)).

Compaction Guard blocks automatic compaction below a ceiling (95% of the window) so that the user, not the default, decides when the conversation is summarized. It measures against the model's full window, so on the new default it holds Claude Code's compaction back from about 367K to about 950K (checked with a scratch run of the PreCompact hook on 2026-12-15).

Two questions followed: is the cost reason true, and if it is, should the plugin follow Claude Code's 400K by default?

**Is it true?** Yes, as arithmetic. Anthropic prices Opus 5.5 and Sonnet 5.5 with no long-context premium, so each turn pays a cache read for the whole conversation, at $0.20 per million tokens on Opus 5.5, and a compaction is paid once ([pricing](https://platform.claude.com/docs/en/about-claude/pricing)). [The cost model](../data/compaction-trigger-cost-model.py), at list prices and with assumed turn sizes, gives:

| Per turn | Cost with compaction near 367K | Cost running to 967K |
|---|---|---|
| 2K new, 1K output | $0.079 | $0.137 (+74%) |
| 4K new, 1.5K output | $0.107 | $0.164 (+53%) |
| 8K new, 2K output | $0.154 | $0.207 (+35%) |

Raising the trigger from 320K to 500K costs +9% to +22% in the same model. The only measurement found, a test by Fin reported as about +10% for that change over more than 700 users, comes through secondary coverage ([The New Stack](https://thenewstack.io/claude-code-400k-autocompact/), [Wisevoter](https://wisevoter.com/world/2026/12/04/anthropic-claude-code-autocompact-400k-default)), and agrees in direction and size.

**What the cost reason leaves out:** what a summary loses. Re-reading, repeated work and wrong work are not in the price, and the same sources report no measured quality effect either way beyond Fin's "no clear drop", also secondhand. Whether earlier compaction is better or worse for a given task depends on the task: some work needs the whole conversation to finish, and some is better started fresh.

## Decision
1. **The plugin's default stays at the model's full window.** The user decides when to compact: sooner to save money, later to finish work that needs the context. This is the purpose of the plugin, not a side effect of it.
2. **The cost of waiting is stated, not hidden.** The README says that holding compaction back costs more per turn, with the figures above and the assumptions, so that choosing to continue is an informed choice.
3. **The user can follow Anthropic's default at any time:** `CLAUDE_CODE_AUTO_COMPACT_WINDOW=400000` makes the plugin measure against 400K. `/autocompact` sets a window the plugin cannot see; the README says so.
4. **The plugin does not change a default to save the user money without their say.** If the plugin ever follows Claude Code's window by default, that is a behaviour change with its own record and a version bump ([0012](0012-version-bump-on-every-plugin-change.md), [0016](0016-release-after-gates-no-channels.md)).
5. **Anthropic's stated reasons are tested, not repeated or dismissed.** A claim goes into the documents as arithmetic with its inputs, or as a quotation with its source.

## Consequences
- A user who lets a session run long pays more per turn than on Claude Code's default; the plugin says so and the warnings at 70% and 85% say where the context stands.
- The decision depends on list prices and assumed turn sizes. If the prices change (the pricing page is dated 2026-12-15 here), rerun the model; it is one file.
- The plugin stays honest in both directions: it does not claim that Anthropic's cost reason is false, and it does not claim that cost is the only thing that matters.

## Evidence
- `python3 -I docs/data/compaction-trigger-cost-model.py` prints the table above.
- Pricing page and model configuration page read on 2026-12-15 ([sources S15 and S18](../sources.md)).
- A scratch run of `pre-compact.sh` on 2026-12-15: automatic compaction at 367K was blocked with the full window, blocked with `CLAUDE_CODE_AUTO_COMPACT_WINDOW=400000`, and allowed at 381K with it.
