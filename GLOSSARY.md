# Glossary

NixOS dotfiles as a flake: hosts, desktop, tools, editors, services, and a coding-agent harness.

## Machine

**host**:
A concrete machine with its own hardware; a directory in `modules/hosts/`, named after nixos-hardware (`dell-xps-13-9320`).
_Avoid_: host config, system, machine (as a module name)

**feature module**:
A module that publishes one tool as a home-manager module and, where a standalone build makes sense, also as a package with its config baked in.
_Avoid_: tool module, package module

**limbo**:
A hung state of a host that looks like sleep: the screen is off, the keyboard backlight is on, and only a hard power-off ends it. It can start on the way into sleep or on resume.
_Avoid_: freeze, black screen, "did not wake up"

## Multiplexing

**classic herdr**:
The original TUI multiplexer (`herdr`, runs inside a host terminal, prefix-based keys). The primary terminal in kitty; retired at cutover.
_Avoid_: old herdr, herdr 0.9, tmux

**herdr core**:
The daemon and `hc` command behind the herdr app: owns panes, terminals, agents and SSH machines. Headless; it does not arrange windows.
_Avoid_: hc (as a product name; hc is its CLI), herdr-server

**herdr app**:
The GUI window that arranges herdr core's terminals into spaces, tabs and layouts. Prefix-free keys by design; draws with its own renderer over libghostty-vt.
_Avoid_: herdr-desktop (the package/repo is `herdr-app`), ghostty

**hybrid phase**:
The current mode: classic herdr in kitty is the primary everyday terminal, herdr app stays installed as a secondary, experimental window with its own separate config. Nothing is removed during it; nothing is carried over either.
_Avoid_: migration period, parallel run

**cutover**:
The removal of classic herdr from the machine — its config, plugins, helper scripts and terminal hosting — leaving herdr app the only multiplexer. Checked at a release checkpoint, not at feature parity.
_Avoid_: switch, uninstall

## Releases

**release**:
A tagged point in the repo's history published for a human reader: what changed since the previous release, across every host, told with text, tables, diagrams and images. Cut by hand when the user decides enough has accumulated. Tagged `v<NixOS branch>.<n>` (`v26.05.1`).
_Avoid_: version, snapshot, changelog entry

**release notes**:
The human-readable body of a release. Written for a person, never for an agent: terse, scannable in about a minute, details folded away. Keeps the same design from release to release.
_Avoid_: changelog, commit log

## Harness

### Agents

**harness**:
The cluster of feature modules that configures the machine's coding agents and the shared infrastructure under them (code search, LSP, model endpoints).
_Avoid_: agent setup, tools cluster, plugins

**main agent**:
The agent for everyday corporate coding (currently pi).
_Avoid_: primary, "the main pi"

**backup agent**:
A corporate agent interchangeable with the main agent for the same tasks (currently opencode).
_Avoid_: secondary, "the second one", alternative

**personal agent**:
The agent for pet projects, public and private, with no access to corporate infrastructure (currently claude).
_Avoid_: pet agent

### Code intelligence

**LSP ownership**:
Binding a language to the single server that owns it in a given agent. LSP priority is read from this table, not from memory.
_Avoid_: LSP priority, LSP coverage

**aft**:
Indexed code search shared by the main and backup agents. Its config is shared; per-agent configs are not introduced.
_Avoid_: code search, index

**semantic search**:
Code search by the meaning of the query, without an exact name.
_Avoid_: meaning search, fuzzy search

**semantic backend**:
The model that builds embeddings for semantic search: a local ONNX model or a corporate model.
_Avoid_: embedding model, embedder

### Context and memory

**native compaction**:
The agent's own built-in management of its context window. It bounds the window and loses accumulated knowledge.
_Avoid_: auto-compact, built-in compaction

**context manager**:
The owner of the agent's context window and of long-term memory that outlives the session. One per agent.
_Avoid_: compaction, summarizer, "context management"

**historian**:
A small model that keeps up with the session and turns it into memory.
_Avoid_: summarizer, background model

**dreamer**:
A model that consolidates memory while the machine is idle.
_Avoid_: consolidator

**corporate model**:
A model reached through the corporate proxy (Protei).
_Avoid_: Protei (as the name of a model class), remote model

**local model**:
A model served on the machine itself.
_Avoid_: llama.cpp (as the name of a model class), local LLM

**handoff skill**:
Matt Pocock's skill (`~/.agents/skills/handoff`) that defines the handoff document: where to save it, what to include, what to reference by path instead of copy. The user invokes it as `/skill:handoff`; the agent never invokes it, but writes the document following it when the work is about to travel.
_Avoid_: handoff command, handoff tool

**handoff document**:
A document written per the handoff skill that carries in-flight work or a question to a session the current context cannot reach. Written for a stated purpose, stored in the temp directory, other artifacts referenced by path and never copied.
_Avoid_: context dump, session export, compaction backup

### System prompt

**per-agent section**:
A part of the system prompt specific to one agent.
_Avoid_: override, add-on section

### pi

**virtual model**:
A model name that is not a physical model but a slot routing to one. The agent's logic picks the concrete model by thinking level and task (e.g. auto → agent_proteya).
_Avoid_: model alias, model selector, "the auto model"

**routed model**:
The physical model a virtual model currently resolves to and that actually runs inference. In pi it lives in session.routedModel.
_Avoid_: target model, resolved model, "the real model"

**steer**:
A pi delivery mode (`deliverAs: "steer"`, pi's default) that joins the agent's in-flight run: delivered after the current turn's tool calls, before the next LLM call — вмешательство в текущий запуск.
_Avoid_: interrupt, steering message

**follow-up**:
A pi delivery mode (`deliverAs: "followUp"`) that waits until the agent has no more tool calls before delivery — дозаправка после запуска. pi-queue-steer-factory sets these modes for interactively typed input.
_Avoid_: followup, pending message

**next-turn**:
A pi delivery mode (`deliverAs: "nextTurn"`) queued for the next user prompt; neither interrupts a run nor triggers one.
_Avoid_: queue, deferred message

**completion wake**:
The moment a finished subagent's result wakes its parent session. Its delivery mode is the `deliverAs` on that result injection; pi-subagents defaults it to **steer** — the mode is baked into its bundled code — so a child can cut into the parent's in-flight turn.
_Avoid_: result notification, callback

**footer**:
pi's status line at the bottom of the screen. A custom setExtensionFooter fully replaces the native footer (which would show the git branch and extension statuses), so extension statuses have to be drawn by hand.
_Avoid_: statusline, status bar
