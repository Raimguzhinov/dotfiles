{ ... }:
let
  mkAiUsagebar =
    {
      lib,
      fetchFromGitHub,
      rustPlatform,
    }:
    rustPlatform.buildRustPackage (finalAttrs: {
      pname = "ai-usagebar";
      version = "1.3.1";

      src = fetchFromGitHub {
        owner = "akitaonrails";
        repo = "ai-usagebar";
        tag = "v${finalAttrs.version}";
        hash = "sha256-9PWYgcdLnBYEUGvgAOSeBRoXjsF21oA/SSAlupFwryE=";
      };
      cargoHash = "sha256-2bsiP89PhxLXCcKf1C896rcZ+OyyhUXkcw96cR1KtwE=";

      # Часть тестов ходит в живые API провайдеров.
      doCheck = false;

      meta = {
        description = "Waybar/Noctalia widget and TUI for tracking multi-provider AI plan usage";
        homepage = "https://github.com/akitaonrails/ai-usagebar";
        license = lib.licenses.mit;
        maintainers = [ ];
        mainProgram = "ai-usagebar";
      };
    });
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages.aiUsagebar = pkgs.callPackage mkAiUsagebar { };
    };

  flake.homeModules.noctalia =
    {
      config,
      pkgs,
      ...
    }:
    {
      home.packages = [
        (pkgs.callPackage mkAiUsagebar { })
      ];

      # Все *.toml из configDir мержатся по алфавиту, поэтому секреты едут
      # отдельным файлом мимо /nix/store.
      sops.templates."noctalia-secrets.toml" = {
        path = "${config.xdg.configHome}/noctalia/secrets.toml";
        content = # toml
          ''
            [plugin_settings."pozzoo/hassio"]
            ha_token = "${config.sops.placeholder."homelab/homeassistant_token"}"
          '';
      };

      programs.noctalia = {
        enable = true;
        settings = {
          dock.enabled = false;
          backdrop.enabled = true;

          shell = {
            font_family = "Inter Nerd Font Display";
            time_format = "{:%H:%M}";
            date_format = "%A, %x";
            offline_mode = false;
            telemetry_enabled = false;
            show_location = true;
            clipboard_enabled = true;
            clipboard_auto_paste = "auto";
            clipboard_history_max_entries = 50;
            avatar_path = "${config.home.homeDirectory}/.face";
            lang = "ru";
            polkit_agent = false;
            settings_show_advanced = false;
            password_style = "default";
            animation = {
              enabled = true;
              speed = 1.5;
            };
          };

          bar = {
            order = [ "main" ];
            main = {
              position = "right";
              thickness = 35;
              background_opacity = 1.0;
              border_width = 0.0;
              shadow = false;
              panel_overlap = 1;
              radius = 0;
              margin_ends = 0;
              margin_edge = 0;
              padding = 6;
              widget_spacing = 8;
              scale = 1.0;
              font_weight = "regular";
              capsule = true;
              capsule_fill = "surface_container";
              capsule_radius = 6.0;
              capsule_opacity = 0.85;
              reserve_space = true;
              start = [
                "control-center"
                "launcher"
                "volume"
                "network"
                "bluetooth"
                "notes"
                "timer"
              ];
              center = [
                "ai_usage"
                "git_companion"
                "hassio"
                "workspaces"
                "active_window"
              ];
              end = [
                "screen_recorder"
                "keyboard_layout"
                "battery"
                "clock"
                "tray"
                "session"
              ];
            };
          };

          plugins = {
            enabled = [
              "noctalia/notes"
              "noctalia/screen_recorder"
              "noctalia/timer"
              "noctalia/world_clock"

              "felipeartur/ai-usagebar"
              "pozzoo/hassio"
              "tphilippot/git_companion"
            ];
            auto_update = "all";
            source = [
              {
                name = "official";
                kind = "git";
                location = "https://github.com/noctalia-dev/official-plugins";
                enabled = true;
              }
              {
                name = "community";
                kind = "git";
                location = "https://github.com/noctalia-dev/community-plugins";
                enabled = true;
              }
            ];
          };

          widget.clock = {
            format = "{:%H:%M}";
            vertical_format = "{:%H\n%M}";
            tooltip_format = "{:%A, %d %B %Y}\n{:%H:%M:%S}";
            scale = 1.0;
            actions = {
              right = "panel-toggle noctalia/world_clock:panel";
            };
          };

          widget.workspaces = {
            label_source = "id";
            style = "regular";
            max_label_chars = 1;
            focused_color = "primary";
            occupied_color = "secondary";
            empty_color = "secondary";
          };

          widget.tray = {
            drawer = true;
            pinned = [
              "AmneziaVPN"
              "Clash-verge"
              "Handy"
              "OBS Studio"
              "spotify-client"
            ];
          };

          widget.volume = {
            device = "output";
            show_label = true;
          };

          # Плагины подтягиваются автоматически из plugins.source; в бар
          # подключаются именованными инстансами (type = "author/plugin:entry")
          widget.screen_recorder = {
            type = "noctalia/screen_recorder:recorder";
          };

          plugin_settings."noctalia/screen_recorder" = {
            audio_source = "both";
          };

          widget.notes = {
            type = "noctalia/notes:notes";
          };

          widget.hassio = {
            type = "pozzoo/hassio:status";
            show_entity_count = false;
          };

          plugin_settings."pozzoo/hassio" = {
            ha_url = "https://homeassistant.nixos.netcraze.pro";
          };

          # Бар-виджет плагина рисует ui.row и не влезает в вертикальный бар
          # (35px), поэтому в баре — статичная иконка, а данные в панели плагина.
          widget.ai_usage = {
            type = "custom_button";
            glyph = "brain";
            tooltip = "Использование AI-планов";
            actions = {
              left = "panel-toggle felipeartur/ai-usagebar:panel";
              right = "exec kitty -e ai-usagebar-tui";
            };
          };

          widget.timer = {
            type = "noctalia/timer:bar";
          };

          widget.git_companion = {
            type = "tphilippot/git_companion:widget";
          };

          plugin_settings."tphilippot/git_companion" = {
            platform = "gitlab";
            group = "uc";
            bar_display_mode = "none";
            refresh_interval = 100;
          };

          control_center = {
            sidebar = "compact";
          };

          theme = {
            mode = "dark";
            source = "builtin";
            builtin = "Rosé Pine";
          };

          wallpaper = {
            enabled = true;
            directory = "${config.home.homeDirectory}/dotfiles/wallpapers";
            default = {
              path = "${config.home.homeDirectory}/dotfiles/wallpapers/nixos.png";
            };
          };

          notification = {
            enable_daemon = true;
            position = "top_right";
            show_app_name = true;
            show_actions = false;
            layer = "overlay";
            scale = 0.95;
          };

          audio = {
            enable_overdrive = true;
            enable_sounds = true;
          };

          shell.panel = {
            open_near_click_control_center = true;
            launcher_placement = "floating";
            launcher_position = "center";
            session_placement = "floating";
            session_position = "center";
          };

          shell.launcher = {
            categories = true;
            compact = false;
          };

          accessibility = {
            ui_scale = 1.0;
          };

          lockscreen = {
            blurred_desktop = false;
          };

          location = {
            auto_locate = false;
            address = "Novosibirsk, Russia";
          };

          osd = {
            position = "top_right";
            orientation = "horizontal";
          };

          osd.kinds = {
            volume = true;
            brightness = true;
            wifi = true;
            bluetooth = true;
            power_profile = true;
            caffeine = true;
            dnd = true;
            lock_keys = true;
            keyboard_layout = false;
          };
        };
      };
    };
}
