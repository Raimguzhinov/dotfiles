# Coding-agent harness

Modules: `harness.nix`, `pi.nix`, `opencode.nix`, `claude.nix`, `herdr.nix`,
`llama-cpp.nix`. Terms in `GLOSSARY.md`, decisions in `docs/adr/`.

- Agent binaries (claude-code, pi, pi-acp, opencode, codex, herdr, ACP
  adapters, skills) come from the `llm-agents` module argument, see ADR-0010.
  Bump with `nix flake lock --update-input llm-agents`.
- Shared settings live in `programs.harness.*` (`harness.nix`); each agent
  module renders them into its own schema.
- MCP servers: package and args in `programs.harness.*`, one entry per client.
  pi and claude take `command` + `args`, opencode takes a `command` list.
- Permission rules: `programs.harness.permissions`, model in ADR-0006, meta-files
  ask and `.env.example` in ADR-0008. pi and
  opencode render them; claude does not use them.
- pi extensions: `piExtensionDeps` and `piExtensionsLock` in `pi.nix`, built
  into the store by `mkPiExtensions` (upstream patches in `postConfigure`).
  To add, remove or bump one: edit `piExtensionDeps`, regenerate the lock with
  `npm install --package-lock-only --legacy-peer-deps` in a scratch dir, port
  the entries into `piExtensionsLock` (linux-x64 optional binaries only, no
  `resolved`), then update `npmDepsHash`.
- aft: version pin `programs.harness.aftVersion`. The binary comes from npm,
  not Nix (cache `~/.cache/aft/bin/`). The "update" at startup is an index
  rebuild, not a software upgrade.
- pi internals: pi is a standalone binary; docs, examples and changelog sit at
  the store path from `readlink -f $(which pi)`, in `libexec/pi` (`docs/`,
  `examples/`, `CHANGELOG.md`); upstream
  github.com/earendil-works/pi. A `tool_call` block (docs/extensions.md) never
  runs the tool and its `reason` reaches the model as the error tool result
  (`packages/agent/src/agent-loop.ts`); the first blocking handler wins.
- pi runtime errors: the session transcript is the log. A provider or
  gateway failure lands as `errorMessage` on the assistant message in
  `~/.pi/agent/sessions/<cwd-slug>/*.jsonl`; `~/.pi/agent/crashes.json`
  holds uncaught exceptions only. Provider endpoints live in
  `~/.pi/agent/models.json` (Protei = LiteLLM gateway: a minimal
  `curl <baseUrl>/chat/completions` with the key from `apiKey` tells an
  outage from a pi bug); routing stats in `~/.pi/agent/protei-auto.json`.
  pi's own runtime code is reachable: `strings -n 8 $(readlink -f $(which pi))`
  dumps the embedded JS bundle — function bodies and string literals included.
- pi undo-redo storage: snapshots live in
  `~/.pi/agent/state/pi-undo-redo/worktrees/<key>/`, `<key>` being a hash of
  the repository path — one directory per repo, not per session; it grows by
  about 120 MB per session in a big repo. `home.activation.piRotate` (`pi.nix`)
  truncates oversized pi logs on activation and, once the state dir passes
  2 GB, drops the snapshot directories untouched for 14 days, oldest first.
  Never delete `<key>` of a repository you still work in: the extension then
  fails its checkpoint with `fatal: not a git repository` until it re-creates
  the directory; the extension's own `/undo-cleanup` is the safe manual prune.
- protei-auto marks a provider failure without delta tokens as a broken
  backend for `CFG.brokenMs`: sticky routing skips it, the pool inverts, and
  the first `stop` clears the marker. `main` and `strict` are one backend
  (same model id, same `baseUrl`), so one failure disqualifies both —
  intended.
- No shared system prompt (dec. 2026-12-01): agents run with stock prompts,
  working rules live in the repo's AGENTS.md. Accepted package defaults, not
  regressions: pi-pomodoro appends its `(REQUIRED)` block to every session's
  system prompt and autostarts its timer; queue-steer's Alt+T lane toggle and
  `app.thinking.cycle` share the key in different modes and do not collide.
 - User-level skills (every repo, every agent): declared inline in
   `harness.nix` (`home.file` with a raw string, see `skills-faq`), deployed
   to `~/.agents/skills` and linked into `~/.claude/skills` by
   `updateLocalSkillSymlinks`. Work skills such as `protei-vpn` live in the
   Home Repo `~/Work/home/.agents/skills`.
- herdr-core (`hc`, `herdr.nix`): a headless terminal runtime separate from the
  herdr TUI, with its own server and agent list. The herdr phone app reaches it
  over SSH. Agents started with `hc run` survive the session and show on the
  phone; agents in herdr TUI panes do not. Config:
  `~/.config/herdr-core/config.toml` from `herdrCoreSettings`. Core starts its
  own transient `hc-serve-*` systemd user units, so the repo has no unit for
  it. `hc update` refuses on Nix: bump `llm-agents` instead.
- Flake checks (perSystem, exposed as `<system>-<name>`): `pi-extensions`
  builds the patched extension bundle, `bash-guard` runs the inline block/pass
  suite, `harness-configs` parses the rendered config files with jq,
  `herdr-config` and `herdr-core-config` parse the rendered herdr and
  herdr-core configs,
  `pi-permission-schema` validates the rendered permission config against the
  schema. Run with `nix flake check`.
