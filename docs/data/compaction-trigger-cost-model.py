# Cost of the compaction trigger, at list prices. Used by docs/adr/0017.
# Run: python3 -I docs/data/compaction-trigger-cost-model.py
#
# Prices are Claude Opus 5.5 per token, from https://platform.claude.com/docs/en/about-claude/pricing
# (read 2026-12-15): cache hit $0.20 per MTok, 1-hour cache write $8 per MTok, output $20 per MTok.
# That page also says Opus 5.5 and Sonnet 5.5 have no long-context premium, so a request costs the
# same per token at 900K as at 100K.
#
# The model: a session grows from a start of S tokens to the trigger T. Each turn reads the whole
# context from the cache, writes g new tokens to it and outputs o tokens. At T a compaction reads
# the context, writes a summary, and the cache restarts from S with a cache write.
# It does NOT price what a summary loses (re-reading, repeated or wrong work), or idle cache expiry.
R, W, O = 0.20e-6, 8e-6, 20e-6


def per_turn(trigger, start=30e3, g=4e3, o=1.5e3, summary=15e3):
    turns = int((trigger - start) / g)
    ctx, total = start, 0.0
    for _ in range(turns):
        total += ctx * R + g * W + o * O
        ctx += g
    total += trigger * R + summary * O + start * W  # the compaction itself
    return total / (turns + 1)


for g, o in [(2e3, 1e3), (4e3, 1.5e3), (8e3, 2e3)]:
    low, full = per_turn(367e3, g=g, o=o), per_turn(967e3, g=g, o=o)
    a, b = per_turn(320e3, g=g, o=o), per_turn(500e3, g=g, o=o)
    print(f"new {g/1e3:.0f}K, out {o/1e3:.1f}K per turn: 367K ${low:.3f}  967K ${full:.3f}  "
          f"(full window {100*(full/low-1):+.0f}%)  320K to 500K {100*(b/a-1):+.0f}%")
