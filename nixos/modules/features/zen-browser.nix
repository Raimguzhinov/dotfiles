{ ... }:
{
  flake.homeModules.zenBrowser =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      zenExe = lib.getExe config.programs.zen-browser.package;
      # baseNameOf оставляет контекст store-пути, а desktop entry на него не проходит
      zenName = builtins.baseNameOf (builtins.unsafeDiscardStringContext zenExe);
    in
    {
      home.file.".config/zen/native-messaging-hosts/com.add0n.node.json".text = ''
        {
          "name": "com.add0n.node",
          "description": "Node Host for Native Messaging",
          "path": "${config.home.homeDirectory}/.config/com.add0n.node/run.sh",
          "type": "stdio",
          "allowed_extensions": [
            "{b8fa78dd-dae1-4839-9d0e-ce5e213083ce}",
            "{5610edea-88c1-4370-b93d-86aa131971d1}",
            "{94782f74-1a58-4332-a803-00006221a9d0}",
            "{3128fe8f-f039-42ea-8b12-126f78387074}",
            "{8db82a75-48fd-452a-81cf-bd40b2e60dac}",
            "{42dce5a2-467b-4d7b-ad11-50f4ab3d03cf}",
            "{086f665e-6a55-4107-9147-f9a14e72b137}",
            "{0bcb72f8-7da8-4071-905c-2de13f5aad3a}",
            "{15a602dd-abe0-4cff-875b-c5acd77727b6}",
            "{5cf4e3be-dd11-4589-befe-1b9e5037792b}",
            "{9d3b260b-886d-4263-b9d6-81d756ee4929}",
            "{4d3bd246-4326-4ec1-bb49-a27cfd57ca08}",
            "{0ff128a1-c286-4e73-bffa-9ae879b244d5}",
            "{65b77238-bb05-470a-a445-ec0efe1d66c4}",
            "{6b954d17-d17c-4a19-8fe6-ee8052a562d6}",
            "{9a71ec90-d0b6-44af-833f-efe418ff8454}",
            "{f73df109-8fb4-453e-8373-f59e61ca4da3}",
            "{d22a1484-dcef-44e9-ab52-80f0f4a331a3}",
            "{0d3afca0-aedf-491f-b0f9-9ffc22113ea8}",
            "{802a552e-13d1-4683-a40a-1e5325fba4bb}",
            "{3e8ae4b2-678d-4a63-8104-4d4d8d3b4f46}",
            "{cd04e15e-6b23-4648-860d-0057602a5c2a}",
            "{8e409c88-e088-4ce8-8506-5a91e6c502a8}",
            "{655859e0-3c86-43a1-9794-88721dacc481}",
            "{00186e07-f704-41ce-90aa-b09d4f49a7db}",
            "{c88f6be2-3757-446b-be27-27eedddbcae0}",
            "{73e2414b-dc86-4e63-8ac6-231e8efe870c}"
          ]
        }
      '';
      home.file.".config/zen/native-messaging-hosts/com.justwatch.gopass.json".text = ''
        {
          "name": "com.justwatch.gopass",
          "description": "Gopass wrapper to search and return passwords",
          "path": "${config.home.homeDirectory}/.config/gopass/gopass_wrapper.sh",
          "type": "stdio",
          "allowed_extensions": [
            "{eec37db0-22ad-4bf1-9068-5ae08df8c7e9}"
          ]
        }
      '';

      programs.zen-browser = {
        enable = true;
        nativeMessagingHosts = [ pkgs.firefoxpwa ];
        policies = {
          AutofillAddressEnabled = true;
          AutofillCreditCardEnabled = false;
          DisableAppUpdate = true;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DefaultBrowserSettingEnabled = true;
          DisableTelemetry = true;
          DontCheckDefaultBrowser = false;
          NoDefaultBookmarks = true;
          OfferToSaveLogins = false;
          PasswordManagerEnabled = false;
          TranslateEnabled = false;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
        };
        profiles.default =
          let
            containers = {
              Personal = {
                color = "blue";
                icon = "fingerprint";
                id = 1;
              };
              Work = {
                color = "yellow";
                icon = "briefcase";
                id = 2;
              };
              Shopping = {
                color = "purple";
                icon = "dollar";
                id = 3;
              };
            };
            spaces = {
              "tmp" = {
                icon = "👽";
                position = 1000;
                theme = {
                  type = "gradient";
                  colors = [
                    {
                      red = 200;
                      green = 200;
                      blue = 200;
                      algorithm = "floating";
                      type = "explicit-lightness";
                    }
                  ];
                  opacity = 0.2;
                  texture = 0.3;
                };
                pins = {
                  "YouTube (fun)" = {
                    url = "https://youtube.com";
                    isEssential = true;
                    position = 101;
                  };
                  "VK Video" = {
                    url = "https://vkvideo.ru/";
                    isEssential = true;
                    position = 102;
                  };
                };
              };
              "dev" = {
                icon = "🛠️";
                container = containers."Work".id;
                position = 2000;
                pins."Local UC" = {
                  isFolderCollapsed = true;
                  editedTitle = true;
                  position = 200;
                  pins = {
                    "UC DEV 1" = {
                      url = "https://localhost:8443";
                      position = 201;
                    };
                    "UC DEV 2" = {
                      url = "https://localhost:28443";
                      position = 201;
                    };
                    "Rapidoc" = {
                      url = "http://localhost:8088";
                      position = 202;
                    };
                    "Swagger" = {
                      url = "http://localhost:8089";
                      position = 202;
                    };
                    "LDAP DEV 1" = {
                      url = "http://localhost:20080";
                      position = 203;
                    };
                    "LDAP DEV 2" = {
                      url = "http://localhost:22080";
                      position = 203;
                    };
                  };
                };
              };
              "nix" = {
                icon = "❄️";
                container = containers."Personal".id;
                position = 3000;
                theme = {
                  type = "gradient";
                  colors = [
                    {
                      red = 150;
                      green = 190;
                      blue = 230;
                      algorithm = "floating";
                      type = "explicit-lightness";
                    }
                  ];
                  opacity = 0.2;
                  texture = 0.5;
                };
                pins = {
                  "Nix awesome" = {
                    isFolderCollapsed = false;
                    editedTitle = true;
                    position = 200;
                    pins = {
                      "Json2Nix" = {
                        url = "https://stevebinary.github.io/json2nix/";
                        position = 201;
                      };
                      "Vimjoyer" = {
                        url = "https://www.vimjoyer.com";
                        position = 202;
                      };
                      "Nix Packages" = {
                        url = "https://search.nixos.org/packages";
                        position = 203;
                      };
                      "Nix Options" = {
                        url = "https://search.nixos.org/options";
                        position = 204;
                      };
                      "Home Manager Options" = {
                        url = "https://home-manager-options.extranix.com";
                        position = 205;
                      };
                      "Noctalia Plugins" = {
                        url = "https://noctalia.dev/plugins";
                        position = 206;
                      };
                    };
                  };
                  "Homelab" = {
                    isFolderCollapsed = false;
                    editedTitle = true;
                    position = 330;
                    pins = {
                      "User Manual" = {
                        url = "https://orangepi.net/wp-content/uploads/2026/01/OrangePi_4_Pro_A733_User-Manual_v1.4.pdf";
                        position = 331;
                      };
                      "DigitalOcean" = {
                        url = "https://cloud.digitalocean.com";
                        position = 332;
                      };
                      "Cloudflare Dash" = {
                        url = "https://dash.cloudflare.com/6d3b9e67b5853b81731bff6d2eb89908/home";
                        position = 333;
                      };
                      "FreeDNS" = {
                        url = "https://freedns.afraid.org/";
                        position = 334;
                      };
                      "Tailscale Console" = {
                        url = "https://console.tailscale.com/admin/machines";
                        position = 335;
                      };
                      "Jellyfin" = {
                        url = "https://jellyfin.nixos.netcraze.pro/web/#/home";
                        position = 336;
                      };
                      "Home Assistant" = {
                        url = "https://homeassistant.nixos.netcraze.pro/home/overview";
                        position = 337;
                      };
                      "Forgejo" = {
                        url = "https://git.nixos.netcraze.pro/";
                        position = 338;
                      };
                      "Nextcloud" = {
                        url = "https://nextcloud.nixos.netcraze.pro/";
                        position = 339;
                      };
                      "qBittorrent" = {
                        url = "https://torrent.nixos.netcraze.pro";
                        position = 340;
                      };
                    };
                  };
                };
              };
              "edu" = {
                icon = "📚";
                container = containers."Personal".id;
                position = 4000;
              };
            };
            pins = {
              "GitHub" = {
                container = containers."Work".id;
                url = "https://github.com";
                isEssential = true;
                position = 101;
              };
              "YouTrack Timetrack" = {
                container = containers."Work".id;
                url = "https://youtrack.protei.ru/timesheets";
                isEssential = true;
                position = 102;
              };
              "Portal" = {
                container = containers."Work".id;
                url = "https://portal.protei.ru";
                isEssential = true;
                position = 103;
              };
              "Cloud" = {
                container = containers."Work".id;
                url = "https://cloud.protei.ru";
                isEssential = true;
                position = 104;
              };
              "Work AI" = {
                container = containers."Work".id;
                url = "https://chat.ai.protei.ru";
                isEssential = true;
                position = 105;
              };
              "Prosto Retro" = {
                container = containers."Work".id;
                url = "https://prostoretro.ru";
                isEssential = true;
                position = 106;
              };
              "Mermaid" = {
                container = containers."Work".id;
                url = "https://mermaid.ai";
                isEssential = true;
                position = 107;
              };
              "Claude" = {
                container = containers."Work".id;
                url = "https://claude.ai";
                isEssential = true;
                position = 108;
              };
              "Amnezia" = {
                container = containers."Personal".id;
                url = "https://m-1140ac3a59cf-3w5hsuiikq-ez.a.run.app/ru";
                isEssential = true;
                position = 101;
              };
              "Keymap Editor" = {
                container = containers."Personal".id;
                url = "https://nickcoutsos.github.io/keymap-editor/";
                isEssential = true;
                position = 102;
              };
              "GitHub [P]" = {
                container = containers."Personal".id;
                url = "https://github.com";
                isEssential = true;
                position = 103;
              };
              "YouTube" = {
                container = containers."Personal".id;
                url = "https://youtube.com";
                isEssential = true;
                position = 104;
              };
              "ChatGPT" = {
                container = containers."Personal".id;
                url = "https://chatgpt.com";
                isEssential = true;
                position = 105;
              };
              "Netcraze" = {
                container = containers."Personal".id;
                url = "https://nixos.netcraze.pro";
                isEssential = true;
                position = 106;
              };
            };
            search = {
              force = true;
              default = "ddg"; # duckduckgo
              engines = {
                google.metaData.alias = "@goo";
                wikipedia-ru.metaData.alias = "@wiki";
                mynixos = {
                  name = "My NixOS";
                  urls = [
                    {
                      template = "https://mynixos.com/search?q={searchTerms}";
                      params = [
                        {
                          name = "query";
                          value = "searchTerms";
                        }
                      ];
                    }
                  ];
                  icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                  definedAliases = [ "@hm" ];
                };
                nix-packages = {
                  name = "NixOS Search";
                  urls = [
                    {
                      template = "https://search.nixos.org/packages";
                      params = [
                        {
                          name = "type";
                          value = "packages";
                        }
                        {
                          name = "query";
                          value = "{searchTerms}";
                        }
                      ];
                    }
                  ];
                  icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                  definedAliases = [ "@nix" ];
                };
                youtube = {
                  name = "YouTube";
                  urls = [ { template = "https://www.youtube.com/results?search_query={searchTerms}"; } ];
                  iconMapObj."16" = "https://www.youtube.com/favicon.ico";
                  definedAliases = [ "@you" ];
                };
                habr = {
                  name = "Habr";
                  urls = [ { template = "https://habr.com/ru/search/?q={searchTerms}"; } ];
                  iconMapObj."16" = "https://habr.com/favicon.ico";
                  definedAliases = [ "@habr" ];
                };
                github = {
                  name = "GitHub";
                  urls = [ { template = "https://github.com/search?q={searchTerms}"; } ];
                  iconMapObj."16" = "https://github.com/favicon.ico";
                  definedAliases = [
                    "@gh"
                    "@git"
                  ];
                };
                gitlab = {
                  name = "GitLab";
                  urls = [ { template = "https://git.protei.ru/search?q={searchTerms}"; } ];
                  iconMapObj."16" = "https://gitlab.com/favicon.ico";
                  definedAliases = [ "@glab" ];
                };
                yandex = {
                  name = "Yandex";
                  urls = [ { template = "https://ya.ru/search?text={searchTerms}"; } ];
                  iconMapObj."16" = "https://yastatic.net/s3/home-static/_/3a/3aad4345be1368a10e2eaa78143a4cb5.png";
                  definedAliases = [ "@ya" ];
                };
                translate = {
                  name = "Yandex Translate";
                  urls = [ { template = "https://translate.yandex.ru/?text={searchTerms}"; } ];
                  iconMapObj."16" = "https://translate.yandex.ru/icons/favicon.ico";
                  definedAliases = [ "@trans" ];
                };
              };
            };
          in
          {
            containersForce = true;
            pinsForce = false;
            spacesForce = true;
            inherit
              containers
              pins
              spaces
              search
              ;
            settings = {
              "extensions.autoDisableScopes" = 0;
              "intl.locale.requested" = "ru,en-US";
              # Use PipeWire camera portal (xdg-desktop-portal) instead of V4L2
              "media.webrtc.camera.allow-pipewire" = true;

              # Addons settings
              "uBlock0@raymondhill.net".settings = {
                selectedFilterLists = [
                  "ublock-filters"
                  "ublock-badware"
                  "ublock-privacy"
                  "ublock-unbreak"
                  "ublock-quick-fixes"
                ];
              };
            };
            keyboardShortcuts = [
              {
                # Enable the quit shortcut to prevent accidental closes
                id = "key_quitApplication";
                disabled = false;
              }
            ];
            # Search addons:
            # nix run github:osipog/nix-firefox-addons#search-addon ublock
            extensions.packages = with pkgs.firefoxAddons; [
              gopass-bridge
              nighttab
              privacy-badger17
              sponsorblock
              tampermonkey
              ublock-origin
              vimium-ff
              web-clipper-obsidian
            ];
          };
      };

      # Zen с открытым WebDriver-портом: только с ним Firefox MCP садится на живую сессию
      home.packages = [
        (pkgs.writeShellScriptBin "${zenName}-dev" ''
          exec ${zenExe} --name ${zenName} --marionette --remote-debugging-port "$@"
        '')
      ];

      # тот же запуск из лаунчера; без MimeType - пусть браузером по умолчанию остаётся обычный Zen
      xdg.desktopEntries."${zenName}-dev" = {
        name = "Zen Browser (devtools)";
        genericName = "Web Browser";
        comment = "Zen с открытым WebDriver-портом для Firefox MCP";
        exec = "${zenName}-dev %U";
        icon = "zen-browser";
        categories = [
          "Network"
          "WebBrowser"
        ];
        settings.StartupWMClass = zenName;
      };
    };
}
