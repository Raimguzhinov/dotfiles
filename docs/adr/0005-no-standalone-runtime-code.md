# No standalone runtime code in the repo; two named exceptions

The repo's rule: **no standalone TS/JS runtime files** and no patch chains longer than one line; home-grown agent runtime is only small inline blocks inside the Nix files, and everything else comes from version-pinned community packages. The original motivation was that demo-grade plugins from a blog repo rotted on every agent update.

Two deliberate exceptions, all substantial inline TS with **no community equivalent**:

- **protei-auto** — model routing between corporate models (speed-based pool switching, strict-model escalation on context overflow, adaptive thinking level) plus the custom footer: pi's `setExtensionFooter` factory receives only `(ui, theme, footerData)`, while every value the footer renders (routed model, thinking level, context fill, tok/s, active tools, extension modes) already lives in the protei-auto closure, so a separate extension would need a data bridge for no functional gain;
- **bash-guard** (ef8e197) — a pre-execution hook on `bash` that blocks reading and searching project files through the shell (`grep`/`rg`/`cat`/`sed`/`head`/`tail`/`find` on files under the repo root) and points the model at the code tools instead; it enforces the AGENTS.md "no bash for code search" rule where a prompt alone kept losing. It has its own flake check (`checks.bash-guard`) with an inline 44-case block/pass suite.

**Gates was a third exception until dec. 2026.** The run-gates/give_up tool pair and its ast-grep standards were removed: the owner does not use them, the agent's flow is skill-driven, and forced verification rituals were net distraction.

Consequences:

- These blocks are maintained by hand against agent updates, like the build-time patches; that cost was accepted consciously.
- Any new home-grown runtime block must justify the same way (no maintained equivalent) or be rejected in favor of a community package.
- Small glue blocks that stay under the one-block rule (e.g. `fork-pane`) are inline code, not exceptions.
