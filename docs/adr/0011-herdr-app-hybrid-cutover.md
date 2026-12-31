# Hybrid phase: cutover to the herdr app, not a migration

The herdr project moved its center of development to herdr core (`hc`) plus the
herdr app (a GUI on libghostty-vt); the TUI we run became maintenance-only
(research note `docs/research/herdr-core-desktop-vs-herdr.md`, kept out of
git). The app's model is incompatible
in two places we accept rather than fight: keys are prefix-free by design, and
TUI plugins (reviewr, yazi, pluck, ohmyzsh, splits-nav) do not exist in the app
world. We decided to run a hybrid phase: the app becomes the primary everyday
window on the XPS while classic herdr stays configured and reachable as the
fallback; nothing is removed and nothing is carried over — the app gets its own
fresh `herdr-app.nix` config. First real use showed the prefix-free keys do not
stick, so keys.json ships the upstream defaults plus the full classic table
restored as `ctrl-a X` sequences (tmux-style); see Consequences for the cost. Remote machines
(thinkpad) move directly to `homeModules.herdrCore` and are attached via
`hc machine` over ssh/tailscale. Sub-agents are decided separately (pi-subagents
migration) and must be resolved before the cutover.

## Considered Options

- Stay on classic herdr: abandoned — upstream activity has moved, and the TUI
  would fossilize under us.
- Immediate migration: abandoned — 15 of ~50 bindings, 5 plugins and the pi
  sub-agent integration break on day one; muscle memory needs a fallback.
- Emulate the leader key with key chains: first rejected (the app docs advise
  against it), adopted after real prefix-free use — the muscle memory is the
  leader itself, and the 1 s cost was accepted knowingly.

## Consequences

- Worktrees live at `~/Work/.herdr/worktrees`. The hybrid phase began with a
  manual symlink onto the classic `~/Work/herdr-worktrees`; the forest has
  since moved to `~/Work/.herdr/worktrees` for real, so both multiplexers
  create checkouts in one forest.
- Cutover is checked at a release checkpoint, not at feature parity (parity
  will never come): when a release is cut with the release skill and the
  machine has fully moved to the nixos-26.11 branch including home-manager,
  ask the user about the fate of classic herdr. On a go: delete
  `nixos/modules/features/herdr.nix` and the `homeModules.herdr` import, the
  `hd` aliases and the kitty-herdr leftovers.
- The app's own known bugs are watched during the hybrid phase, not worked
  around: alert-sound crash (#1951 — if it fires, `sounds.enabled = false`),
  no kitty graphics in local panes on Linux (#1147 → no yazi previews in
  panes), DPMS SIGABRT (#1051), 1 px at 125% scaling (#1856).
- The prefix is sequences, not a mode: a bare `ctrl+a` waits
  `PENDING_INPUT_TIMEOUT` (1 s) before replaying to the program, and there is
  no pending-sequence indicator (upstream #1488). Classic bindings with no app
  command (detach, copy mode, edit_scrollback, worktree dialogs, goto, pluck,
  ohmyzsh reload) are dropped, not faked; popups await upstream #677.
- The `bottom-tabs` layout is a hand copy of the shipped `main.json`: upstream
  layout changes merge into it by hand, and until the user picks it once with
  `layout.switch` the app still opens on `main`.
- `herdr-app.nix` deliberately duplicates `mkQuietSound` and the sound gain
  constants from `herdr.nix`; do not deduplicate them back into the module
  that cutover deletes.
- settings.json pins the desktop font (`JetBrainsMono Nerd Font`, 10.5) to
  match every other terminal on the machine.

## Update (2026-12-31): classic herdr is primary again

After living with the app as the main window, the user stepped back from the
radical cutover: herdr app is still raw, so classic herdr in kitty is the
primary terminal again (`Mod+Return` kitty, `Mod+Shift+Return`
`kitty --class=herdr herdr`). The app stays installed as a secondary window;
its own key config (the classic prefix table via sequences) stays as it is.
The cutover checkpoint above still applies, but only when the owner asks for
it.
