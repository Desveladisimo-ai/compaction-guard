# 0016: Release after the gates, with no channels and no personal soak, except for risky changes

- Status: Accepted
- Date: 2026-12-01

## Context
A new version reaches a user only when its version string changes and the user updates: auto-update is off by default for marketplaces that are not Anthropic's own, so people update on purpose ([host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)). Claude Code documents two ways to test before everyone gets a change: release channels (a second marketplace with a different name pointing at a `stable` or `latest` branch, or `owner/repo#ref` on the add command), and a local load with `--plugin-dir`.

This plugin has one maintainer and a small user base. Plugins in the same field release often as plain versions: on 2026-12-01 the latest releases were v7.0.2 for superpowers, v17.1.2 for claude-mem and v0.15.0 for claude-hud, none marked as a pre-release (GitHub releases API). Whether they test privately first cannot be seen from outside.

The question came up with 0.2.0 (the agent launch questions): merge after the gates, or use the branch personally for a few days first.

## Decision
1. **Release from `main` after the gates.** A change merges when the seven required checks pass (tests on macOS, Ubuntu and Windows, ShellCheck, secret scan, plugin and marketplace validation, version bump) and the behaviour it changes was checked in a real Claude Code client: `claude -p` for hook behaviour, and a session driven through a pseudo-terminal when the change appears in the interface.
2. **No release channels.** A second marketplace needs a second name, two refs to keep in step, and an install path users must choose between, for a plugin whose users already choose when to update. Revisit if a release regresses for users, or if a change of the kind in point 3 needs outside testers.
3. **A personal soak (days of own use through `--plugin-dir`) is required only for changes that can lose or block work, or change what is stored.** That means: a hook that blocks or denies, anything that deletes or rewrites state, a change to the handoff format or location. Additive changes that only ask, warn or add context, and that have an off switch, do not need it.
4. **Every behaviour change is stated at the top of the release notes and in the README, with the setting that turns it off.** A user who updates must not meet a new prompt without having been told.
5. **A wrong default is fixed forward.** If a default turns out too noisy or too quiet it is a patch release with a new version string; the user's own setting already overrides it in the meantime.

## Consequences
- Releases are fast and each one is traceable to its gates and its real-client check.
- A change that is only wrong in feel (the right number of questions, for instance) is found by use after release, not before. That is accepted because the cost of a wrong feel here is one extra question or one missed one, and the setting is one variable.
- The soak class is a short, written list, so the choice does not depend on mood.

## Evidence
0.2.0 (agent launch questions) is in the no-soak class: it only asks, it never denies, it has two off switches, and it fails open ([0015](0015-ask-before-agent-launches.md)). Its behaviour was checked with `claude -p` (launch 1 ran, launch 2 was stopped with the question) and in an interactive session driven through a pseudo-terminal (the question and its three choices were on screen). Earlier 0.1.x releases followed the same practice; the CHANGELOG records the real-client check for each.
