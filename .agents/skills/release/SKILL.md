---
name: release
description: Cut a release of this dotfiles repo. Build the release notes bundle from git history and host evals, write the release story in Russian, and once the user approves the preview, sign the tag and publish the release. Use when the user wants to cut a release, tag a version, or see what changed between two releases.
---

# Release

A **release** and its **release notes** are defined in `GLOSSARY.md`. The
skill lives outside the Nix tree (ADR 0009). Its toolchain (typst, pinned
fonts, python) comes from the `release` devshell, so every render looks the
same.

## Cut a release

Nothing is tagged, pushed or published before the user approves the preview in
step 4.

1. Take `PREV` as the last release tag,
   `git describe --tags --abbrev=0 --match 'v[0-9]*' HEAD`, and `TARGET` as
   `HEAD` of the current branch.
2. Build the bundle into a scratch directory (see below). The builder prints
   `version: v<NixOS branch>.<n>`, the next number after the last tag of the
   NixOS branch at `TARGET`. Classify any `unclassified:` files first.
3. Read the commit log, the final `PREV..TARGET` diff, the packages table,
   the matrix and the grids, then write the story to a file outside `OUT`
   following **Story** below. Show it to the user and rebuild with
   `--story FILE`.
4. Render `notes.md` to HTML (`nix run nixpkgs#pandoc -- notes.md -f gfm -t
   html5 -s`) next to the PNGs, open it in the browser, and fix what the user
   asks until they approve.
5. Publish: `.agents/skills/release/publish.sh VERSION TARGET OUT`. It creates
   the signed annotated tag, verifies it, pushes it, and publishes the release
   at once with every PNG as an asset and the notes' images pointing at the
   tag's download URLs. Signing needs the user's YubiKey: if it fails, stop and
   ask the user to plug it in. `gh` needs write access to the repo's contents.
   Give the user the release URL.

## Story

The story is the only prose in the notes: Russian, natural language, at most
4 short paragraphs and 1500 characters, about a minute to read. Even a
release spanning hundreds of commits gets the same length.

- **Describe the net change between `PREV` and `TARGET`.** A feature added
  and removed inside the range has a zero net diff and stays out of the
  story, even when its commits appear in the log.
- **The subject is this repo's configuration.** Write what our config does
  differently (`В niri добавлено…`, `Для pi добавлены…`), not what an
  upstream project can do (`niri умеет…`, `у pi появились…`). The reader
  should see changes to their machines, not a product release.
- **Russian dev jargon stays.** Use the established terms and
  transliterations (`скиллы`, `субагенты`, `флейк`, `бинарники`,
  `транскрипты`, `бандл`, `коммиты`), and keep product/config names in Latin
  (`pi`, `niri`, `Zen Browser`, `swap`, `MCP`). Do not translate jargon into
  neutral Russian (`навыки` for skills) or invent transliterations; check
  questionable spellings against Russian sources.
- **Ideas, not lists.** Tell the idea behind the changes, what the user's
  machines now do differently, and why. Never repeat package or module
  lists, versions, counts or commit subjects.

The story is ready when every claim is true of the final diff, it reads as a
change in this repo rather than an upstream release, and the terms are
spelled the way Russian developers write them.

## Build the bundle

```bash
nix develop ~/dotfiles/nixos#release -c \
  .agents/skills/release/bundle.py [--version vYY.MM.N] [--story FILE] PREV TARGET OUT
```

- `PREV`: the previous release tag. Pass `""` for the first release: the
  bundle then has no commit log and no highlighted changes.
- `TARGET`: the commit to release, usually `HEAD`.
- `--version`: omit it to take the next number after the last
  `v<NixOS branch>.*` tag. The NixOS branch is read from the `nixpkgs` input
  of `nixos/flake.nix` at `TARGET`.
- `--story`: the story file from step 3, paragraphs separated by blank lines.
  More than 4 paragraphs or 1500 characters fails the build.

`OUT` receives `notes.md`, `card.png`, `apps-<host>.png` per host with apps
and `matrix.png`. `notes.md` is in Russian and holds, in this order: the card,
the story, the app grids, then folded blocks for the changed packages, the hosts ×
feature-modules matrix, the flake inputs table and the commit log by area. The
builder reads git, `nix eval` and binary caches only and never calls GitHub.

Packages come from `nix eval` of every `nixosConfigurations` and
`darwinConfigurations` host of the flake at each ref, read straight from git
(`git+file://...?rev=`), so the working tree is never checked out and nothing
is built. A host's packages are `environment.systemPackages` plus the
home-manager `home.packages` of user `dias`, keyed by name with their version.
The card counts added, removed and updated (host, package) pairs. The first
release lists every package instead. One eval of this flake takes about 15 s.

App grids show the desktop entries (`share/applications/*.desktop` without
`NoDisplay` or `Hidden`) and darwin `Applications/*.app` of the target ref's
packages, plus those of packages removed since `PREV`. Package paths are
fetched with `nix build --max-jobs 0`, so a path that is neither in the local
store nor in a binary cache is skipped, never built. Its apps are absent from
the grid. An app is added or removed when its package is. The icon comes from
the package's hicolor theme or pixmaps (SVG or PNG), otherwise the tile shows
the first letter of the name.

The matrix comes from the host sources at each ref: a host is a directory under
`nixos/modules/hosts/` that defines `flake.nixosConfigurations.<name>` or
`flake.darwinConfigurations.<name>`. Its modules are the uncommented
`nixosModules.<name>` and `homeModules.<name>` references that a file in
`nixos/modules/features/` exports. A module enabled on no host is left out.

## Classify unknown files

Every file that matches no row of `areas.tsv` is printed as
`unclassified: <path>`, and its commits land in Other. Show the list to the
user and ask which area each file belongs to. Add the answers to `areas.tsv`
(`<area><TAB><glob>`, first match wins, `**/` spans directories) and rebuild.

## Test

```bash
nix develop ~/dotfiles/nixos#release -c .agents/skills/release/test.sh
```

The card and matrix tests compare against `testdata/*.png`. After an intended
design change, rerun with `UPDATE_GOLDEN=1`, look at the images, and commit
them.
