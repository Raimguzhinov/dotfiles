{ ... }:
let
  # -6 умеренно (peak -16 dB) | -12 заметно тише (-22) | -18 фоновый мягкий (-28)
  doneSoundGainDb = -12;
  requestSoundGainDb = -18;

  # The app bundles the same two MP3s but the nix package does not install
  # them, and its sounds settings are paths, so ship attenuated copies. The
  # source is the classic herdr package (kept here as an input, not through
  # herdr.nix, so cutover can delete that module without breaking sounds).
  # This copy of herdr.nix's mkQuietSound is deliberate: herdr.nix is deleted
  # at cutover, so the shared shape must not live there (ADR-0011).
  mkQuietSound =
    pkgs: herdr: name: gainDb:
    pkgs.runCommand "herdr-app-quiet-${name}.mp3" { nativeBuildInputs = [ pkgs.ffmpeg-headless ]; } # bash
      ''
        ffmpeg -nostdin -loglevel error \
          -i ${herdr.src}/assets/sounds/${name}.mp3 \
          -af volume=${toString gainDb}dB \
          -codec:a libmp3lame -q:a 2 "$out"
      '';

  appSettings = pkgs: herdr: {
    telemetry = false;
    updates = "off";
    notifications = "system";
    theme = "kitty";
    font = "JetBrainsMono Nerd Font";
    font_size = 14.5;
    font_weight = 300;
    font_ligatures = true;
    zoom = 1;
    sounds = {
      enabled = true;
      done = mkQuietSound pkgs herdr "done" doneSoundGainDb;
      blocked = mkQuietSound pkgs herdr "request" requestSoundGainDb;
    };
    terminal_scroll_speed = 0.7;
    # Shared worktree forest for both multiplexers (ADR-0011): the classic
    # ~/Work/herdr-worktrees it once symlinked onto has moved here for real.
    worktrees.directory = "~/Work/.herdr/worktrees";
  };

  # Shipped defaults (kept as the base) plus the classic prefix table. The
  # user's muscle memory is tmux-style: every classic "prefix+X" binding is a
  # "ctrl-a X" key sequence (GPUI resolves sequences; a pressed prefix waits
  # 1 s before replaying, so a bare ctrl+a reaches zsh/vim one second late,
  # and there is no pending-sequence indicator, upstream #1488). keys.json is
  # fully owned by whoever edits it, so this file carries the whole set; new
  # upstream defaults must be merged by hand. The app also writes
  # settings.json (Settings > Look); a switch overwrites that drift.
  baseGlobal = {
    "alt-1" = "space.select:1";
    "alt-2" = "space.select:2";
    "alt-3" = "space.select:3";
    "alt-4" = "space.select:4";
    "alt-5" = "space.select:5";
    "alt-6" = "space.select:6";
    "alt-7" = "space.select:7";
    "alt-8" = "space.select:8";
    "alt-9" = "space.select:9";
    "alt-h" = "pane.go:left";
    "alt-j" = "pane.go:down";
    "alt-k" = "pane.go:up";
    "alt-l" = "pane.go:right";
    "alt-left" = "pane.go:left";
    "alt-right" = "pane.go:right";
    "alt-shift-h" = "pane.swap:left";
    "alt-shift-j" = "pane.swap:down";
    "alt-shift-k" = "pane.swap:up";
    "alt-shift-l" = "pane.swap:right";
    "ctrl-+" = "app.zoom_in";
    "ctrl--" = "app.zoom_out";
    "ctrl-0" = "app.zoom_reset";
    "ctrl-=" = "app.zoom_in";
    "ctrl-1" = "tab.select:1";
    "ctrl-2" = "tab.select:2";
    "ctrl-3" = "tab.select:3";
    "ctrl-4" = "tab.select:4";
    "ctrl-5" = "tab.select:5";
    "ctrl-6" = "tab.select:6";
    "ctrl-7" = "tab.select:7";
    "ctrl-8" = "tab.select:8";
    "ctrl-9" = "tab.select:9";
    "ctrl-pagedown" = "tab.next";
    "ctrl-pageup" = "tab.prev";
    "ctrl-tab" = "tab.next";
    "ctrl-shift-tab" = "tab.prev";
    "alt-]" = "tab.next";
    "alt-[" = "tab.prev";
    "ctrl-h" = "tab.prev";
    "ctrl-l" = "tab.next";
    "ctrl-shift-pagedown" = "space.next";
    "ctrl-shift-pageup" = "space.prev";
    "alt-down" = "agent.next";
    "alt-up" = "agent.prev";
    "ctrl-?" = "app.help";
    "ctrl-shift-/" = "app.help";
    "ctrl-shift-?" = "app.help";
    "ctrl-shift-b" = "layout.toggle:sidebar";
    "ctrl-shift-n" = "space.new";
    "ctrl-shift-t" = "tab.new";
    "ctrl-shift-k" = "mod.open:picker";
    "ctrl-shift-p" = "app.palette";
    "ctrl-," = "app.settings";
    "ctrl-shift-o" = "pane.split:right";
    "ctrl-shift-e" = "pane.split:down";
    "ctrl-shift-w" = "tab.close";
    "ctrl-shift-x" = "pane.close";
    "ctrl-shift-z" = "pane.zoom";
    "ctrl-shift-l" = "layout.switch";
    "f2" = "tab.rename";
    "shift-f2" = "space.rename";
  };

  baseTerminal = {
    # Nix leaves \uXXXX literal, so the control characters come from JSON.
    "ctrl-backspace" = "send:" + builtins.fromJSON "\"\\u0017\"";
    "ctrl-left" = "send:" + builtins.fromJSON "\"\\u001bb\"";
    "ctrl-right" = "send:" + builtins.fromJSON "\"\\u001bf\"";
    "ctrl-shift-c" = "terminal.copy";
    "ctrl-shift-v" = "terminal.paste";
    "ctrl-shift-f" = "terminal.search";
    "ctrl-v" = "terminal.paste_image";
    "ctrl-insert" = "terminal.copy";
    "shift-insert" = "terminal.paste";
  };

  # Self-managed yazi toggle (the user's idea): the pane the key opens runs
  # this script; if a terminal in this tab already carries the role=yazi
  # label the script put on its own terminal, it closes that pane and itself,
  # otherwise it labels its terminal and execs yazi. Verified live against
  # 0.1.20: pane.close works on the caller's own pane. Kept as a plain string
  # embedded in argv (no package); the app runs argv in the user's login
  # shell, so hc, herdr-app, jq and yazi resolve from PATH.
  yaziToggleScript = # bash
    ''
      me="$HC_TERMINAL_ID"
      if [ -z "$me" ]; then exec yazi; fi
      my_tab="$(hc get "$me" | jq -r '.labels."herdr.tab" // empty')"
      old=""
      for t in $(hc ls --json | jq -r '.terminals[] | select(.state=="live") | .address'); do
        if [ "$t" = "$me" ]; then continue; fi
        info="$(hc get "$t")"
        tab="$(printf '%s' "$info" | jq -r '.labels."herdr.tab" // empty')"
        role="$(printf '%s' "$info" | jq -r '.labels.role // empty')"
        if [ "$role" = yazi ] && [ "$tab" = "$my_tab" ]; then old="$old $t"; fi
      done
      if [ -n "$old" ]; then
        panes="$(herdr-app ls)"
        for t in $old; do
          pane="$(printf '%s' "$panes" | jq -r --arg x "$t" 'first(.spaces[].tabs[].terminals[]? | select(.terminal==$x) | .pane) // empty')"
          if [ -n "$pane" ]; then herdr-app do pane.close "{\"pane\":\"$pane\"}" >/dev/null; else hc kill "$t" >/dev/null; fi
        done
        me_pane="$(printf '%s' "$panes" | jq -r --arg x "$me" 'first(.spaces[].tabs[].terminals[]? | select(.terminal==$x) | .pane) // empty')"
        if [ -n "$me_pane" ]; then herdr-app do pane.close "{\"pane\":\"$me_pane\"}" >/dev/null; fi
        exit 0
      fi
      hc label "$me" role=yazi >/dev/null
      exec yazi
    '';

  # Classic bindings with no app counterpart are dropped, not faked: detach,
  # copy mode, edit_scrollback, worktree dialogs, goto, pluck, ohmyzsh
  # reload; popups (scratch/lazygit/lazydocker) await upstream #677 and
  # ctrl-a t opens a plain terminal instead.
  classicKeys = {
    "ctrl-a ?" = "app.help";
    "ctrl-a shift-s" = "app.settings";
    "ctrl-a w" = "space.select";
    "ctrl-a b" = "layout.toggle:sidebar";
    "ctrl-a shift-w" = "space.rename";
    "ctrl-a shift-d" = "space.close";
    "ctrl-a n" = "tab.new";
    "ctrl-a shift-t" = "tab.rename";
    "ctrl-a ," = "tab.rename";
    "ctrl-a shift-x" = "tab.close";
    "ctrl-a v" = "pane.split:right";
    "ctrl-a %" = "pane.split:right";
    "ctrl-a -" = "pane.split:down";
    "ctrl-a \"" = "pane.split:down";
    "ctrl-a x" = "pane.close";
    "ctrl-a z" = "pane.zoom";
    "ctrl-a shift-p" = "pane.rename";
    "ctrl-a h" = "pane.go:left";
    "ctrl-a j" = "pane.go:down";
    "ctrl-a k" = "pane.go:up";
    "ctrl-a l" = "pane.go:right";
    "ctrl-a left" = "pane.go:left";
    "ctrl-a down" = "pane.go:down";
    "ctrl-a up" = "pane.go:up";
    "ctrl-a right" = "pane.go:right";
    "ctrl-a shift-h" = "pane.swap:left";
    "ctrl-a shift-j" = "pane.swap:down";
    "ctrl-a shift-k" = "pane.swap:up";
    "ctrl-a shift-l" = "pane.swap:right";
    "ctrl-a t" = "terminal.open";
    "ctrl-a /" = "app.palette";
    "ctrl-a p" = "mod.open:picker";
    # The same two commands the tab-row's Changes button runs (verified live
    # against the 0.1.20 binary: sheet-tabs/main.js runs layout.select then
    # layout.show). With changes as the panel's only entry point and no key
    # for the files panel, one toggle is enough to reproduce the click.
    "ctrl-a u" = {
      command = "layout.toggle";
      args = {
        id = "panel";
      };
    };
    # Self-managed yazi pane toggle (see yaziToggleScript above).
    "ctrl-a o" = {
      command = "terminal.open";
      args = {
        argv = [
          "sh"
          "-c"
          yaziToggleScript
        ];
        place = "right";
      };
    };
    # Classic bare keys outside the prefix (these take readline kill-line,
    # newline and agent keys back from the shipped defaults).
    "ctrl-j" = "space.next";
    "ctrl-k" = "space.prev";
    "ctrl-shift-j" = "agent.next";
    "ctrl-shift-k" = "agent.prev";
    # Classic alt+h/j/k/l resized panes; the shipped default navigates,
    # navigation stays on ctrl-a h/j/k/l.
    "alt-h" = "pane.resize:left";
    "alt-j" = "pane.resize:down";
    "alt-k" = "pane.resize:up";
    "alt-l" = "pane.resize:right";
  };

  # Classic 1..9 ranges have no range syntax in keys.json.
  digitSeq =
    prefix: sep: command:
    builtins.listToAttrs (
      builtins.genList (i: {
        name = "${prefix}${sep}${builtins.toString (i + 1)}";
        value = "${command}:${builtins.toString (i + 1)}";
      }) 9
    );

  appKeys = {
    global =
      baseGlobal
      // classicKeys
      // digitSeq "ctrl-a" " " "tab.select"
      // digitSeq "ctrl-a" " shift-" "space.select"
      // digitSeq "ctrl-shift-" "" "agent.select";
    terminal = baseTerminal;
  };

  # Copy of defaults/layouts/main.json with the tab bar moved to the bottom
  # (classic herdr had tab_bar_position = "bottom"). Shipped layouts are
  # overwritten on start, so this is a private layout, switched on once with
  # layout.switch on first launch. A copy means upstream layout changes must
  # be merged into this file by hand (ADR-0011).
  mkGapSet = gap: {
    sheet = {
      background = "chrome";
      corners = null;
      gap = gap;
      divider = null;
    };
    main = {
      background = "chrome";
      content.pane = {
        gap = gap;
        border = {
          width = 1;
          color = "border";
        };
        corners = {
          radii = [
            11
            11
            11
            11
          ];
          outside = "chrome";
        };
      };
    };
    panel = {
      background = "background";
      corners = {
        radii = [
          11
          11
          11
          11
        ];
        outside = "chrome";
      };
      padding = 0;
    };
  };

  bottomTabsLayout =
    let
      sidebar = {
        id = "sidebar";
        type = "column";
        size.px = 268;
        min = 44;
        max = 480;
        resizable = false;
        children = [
          {
            id = "sidebar-top";
            type = "block";
            size.px = 46;
            window_drag = true;
            content = {
              mod = "sheet-side";
              props.part = "top";
            };
          }
          {
            id = "sidebar-lists";
            type = "column";
            divider = {
              width = 1;
              color = "border";
              hover = "accent";
              active = "accent";
            };
            children = [
              {
                id = "spaces";
                type = "block";
                size.weight = 1;
                min = 90;
                content = {
                  mod = "sheet-side";
                  props.part = "spaces";
                };
              }
              {
                id = "agents";
                type = "block";
                size.weight = 1;
                min = 90;
                content = {
                  mod = "sheet-side";
                  props.part = "agents";
                };
              }
            ];
          }
          {
            id = "sidebar-footer";
            type = "block";
            size.px = 32;
            content = {
              mod = "sheet-side";
              props.part = "foot";
            };
          }
        ];
      };
    in
    {
      id = "root";
      type = "row";
      options = {
        pane_gaps = {
          kind = "choice";
          label = "Pane gaps";
          description = "Space between split panes.";
          default = "off";
          choices = [
            {
              value = "off";
              label = "Off";
            }
            {
              value = "4";
              label = "4";
            }
            {
              value = "8";
              label = "8";
            }
            {
              value = "12";
              label = "12";
            }
          ];
          set = {
            "4" = mkGapSet 4;
            "8" = mkGapSet 8;
            "12" = mkGapSet 12;
          };
        };
        sidebar_button = {
          kind = "choice";
          label = "Sidebar button";
          description = "What clicking the sidebar button does.";
          default = "rail";
          choices = [
            {
              value = "rail";
              label = "Fold to rail";
            }
            {
              value = "hide";
              label = "Hide";
            }
          ];
        };
        space_marks = {
          kind = "choice";
          label = "Space marks";
          description = "How spaces are marked in the sidebar.";
          default = "color";
          choices = [
            {
              value = "color";
              label = "Color";
            }
            {
              value = "letter";
              label = "Letter";
            }
          ];
        };
        helpers = {
          kind = "choice";
          label = "Helpers";
          description = "How an agent's helpers start in the agents list. Your own folds are kept.";
          default = "show";
          choices = [
            {
              value = "show";
              label = "Show";
            }
            {
              value = "folded";
              label = "Folded";
            }
          ];
        };
      };
      preview = "mods/sheet-tabs/preview.svg";
      titlebar = "none";
      traffic_lights = [
        12
        16
      ];
      background = "chrome";
      terminal_padding = [
        6
        18
      ];
      children = [
        sidebar
        {
          id = "work";
          type = "column";
          resizable = false;
          children = [
            {
              id = "work-body";
              type = "row";
              resizable = false;
              children = [
                {
                  id = "sheet-left-margin";
                  type = "row";
                  size.px = 8;
                  hidden = true;
                  children = [ ];
                }
                {
                  id = "sheet";
                  type = "row";
                  background = "background";
                  corners = {
                    radii = [
                      11
                      11
                      11
                      11
                    ];
                    outside = "chrome";
                  };
                  children = [
                    {
                      id = "main";
                      type = "block";
                      background = "border";
                      content = {
                        tab = "active";
                        pane = {
                          gap = 1;
                          background = "background";
                          border = {
                            width = 1;
                            color = "background";
                          };
                          focus = {
                            width = 1;
                            color = "accent";
                          };
                          focus_lone = false;
                          veil = 0.15;
                          lone = true;
                          header = {
                            content.mod = "sheet-pane";
                            program_background = true;
                            height = 32;
                          };
                        };
                      };
                    }
                    {
                      id = "panel";
                      type = "column";
                      hidden = true;
                      size.px = 368;
                      min = 280;
                      max = 900;
                      children = [
                        {
                          id = "panel-body";
                          type = "stack";
                          active = "changes";
                          children = [
                            {
                              id = "files";
                              type = "block";
                              content = {
                                mod = "files";
                                props.bare = true;
                              };
                            }
                            {
                              id = "changes";
                              type = "block";
                              content = {
                                mod = "changes";
                                props.bare = true;
                              };
                            }
                          ];
                        }
                      ];
                      padding = [
                        1
                        0
                      ];
                    }
                  ];
                  divider = {
                    width = 1;
                    color = "border";
                  };
                }
                {
                  id = "sheet-right-margin";
                  type = "row";
                  size.px = 8;
                  children = [ ];
                }
              ];
            }
            {
              id = "work-bottom";
              type = "row";
              size.px = 8;
              children = [ ];
            }
            {
              id = "tabs";
              type = "block";
              size.px = 46;
              window_drag = true;
              content.mod = "sheet-tabs";
            }
          ];
        }
      ];
    };

  # The user's kitty palette (nixos/modules/features/kitty.nix: background,
  # foreground, color0..15), so the app's terminals match kitty. The two lists
  # are duplicated on purpose: kitty.nix keeps its literal colors for
  # readability, so a palette change must be made in both files. Format
  # follows defaults/themes/*.json; selection and cursor are not in kitty's
  # config, they are the palette's bright black and foreground.
  kittyTheme = {
    background = "#181818";
    foreground = "#ffffff";
    selection = "#616161";
    cursor = "#ffffff";
    ansi = [
      "#181818"
      "#f62b5a"
      "#47b413"
      "#e3c401"
      "#24acd4"
      "#f2affd"
      "#13c299"
      "#e6e6e6"
      "#616161"
      "#ff4d51"
      "#35d450"
      "#e9e836"
      "#5dc5f8"
      "#feabf2"
      "#24dfc4"
      "#ffffff"
    ];
  };

  jsonFiles = pkgs: herdr: {
    settings = (pkgs.formats.json { }).generate "herdr-app-settings.json" (appSettings pkgs herdr);
    keys = (pkgs.formats.json { }).generate "herdr-app-keys.json" appKeys;
    layout = (pkgs.formats.json { }).generate "herdr-app-layout.json" bottomTabsLayout;
    theme = (pkgs.formats.json { }).generate "herdr-app-theme.json" kittyTheme;
  };

in
{
  perSystem =
    {
      lib,
      pkgs,
      llm-agents,
      system,
      ...
    }:
    lib.optionalAttrs
      (builtins.elem system [
        "x86_64-linux"
        "aarch64-linux"
      ])
      {
        packages.herdr-app = llm-agents.herdr-app;
        checks.herdr-app-config =
          pkgs.runCommand "herdr-app-config" { nativeBuildInputs = [ pkgs.python3 ]; }
            ''
              python3 -c 'import json,sys; [json.load(open(p)) for p in sys.argv[1:]]' \
                ${builtins.concatStringsSep " " (builtins.attrValues (jsonFiles pkgs llm-agents.herdr))}
              touch "$out"
            '';
      };

  flake.homeModules.herdrApp =
    {
      lib,
      pkgs,
      llm-agents,
      ...
    }:
    let
      herdrApp = llm-agents.herdr-app;
      files = jsonFiles pkgs llm-agents.herdr;
    in
    {
      # herdr-core arrives as a runtime dependency of the app (PATH wrapper);
      # the explicit herdr-core module wins over it, which is intended.
      home.packages = [ herdrApp ];

      # Writable copies, not symlinks: the app edits settings.json itself.
      home.activation.setupHerdrApp = lib.mkAfter /* bash */ ''
        set -euo pipefail

        config_dir="$HOME/.config/herdr-app"

        mkdir -p "$config_dir/layouts" "$config_dir/themes"
        install -m600 ${files.settings} "$config_dir/settings.json"
        install -m600 ${files.keys} "$config_dir/keys.json"
        install -m600 ${files.layout} "$config_dir/layouts/bottom-tabs.json"
        install -m600 ${files.theme} "$config_dir/themes/kitty.json"
        # The tokyo-night copy predates the kitty palette; drop it so the theme
        # picker only offers "kitty".
        rm -f "$config_dir/themes/tokyo-night.json"
      '';
    };
}
