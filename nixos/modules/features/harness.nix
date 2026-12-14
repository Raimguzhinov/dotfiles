# Общий харнесс агентов (pi, claude-code, opencode): единый store скиллов
# ~/.agents/skills.
# Остальная агент-специфика остаётся в своих модулях (pi.nix, claude.nix,
# opencode.nix).
{ inputs, ... }:
{
  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    let
      configFiles =
        lib.concatMapAttrs
          (
            host: nixos:
            lib.concatMapAttrs (
              user: hm:
              lib.mapAttrs' (name: lib.nameValuePair "${host}-${user}-${name}") (
                hm.programs.harness.configFiles or { }
              )
            ) (nixos.config.home-manager.users or { })
          )
          (
            lib.filterAttrs (
              _: nixos: nixos.pkgs.stdenv.hostPlatform.system == system
            ) inputs.self.nixosConfigurations
          );
    in
    {
      checks.harness-configs =
        pkgs.runCommand "harness-configs"
          {
            nativeBuildInputs = [ pkgs.jq ];
          }
          ''
            ${lib.concatStrings (
              lib.mapAttrsToList (name: file: ''
                echo ${name}
                jq empty ${file}
              '') configFiles
            )}
            touch "$out"
          '';
    };

  flake.homeModules.harness =
    {
      config,
      lib,
      pkgs,
      pkgs-unstable,
      llm-agents,
      ...
    }:
    let
      # engineering (20) + productivity (7) из mattpocock/skills. misc и
      # in-progress намеренно не ставим
      mattpocockSkills = [
        "ask-matt"
        "codebase-design"
        "code-review"
        "diagnosing-bugs"
        "domain-modeling"
        "grill-with-docs"
        "implement"
        "implement-spec"
        "improve-codebase-architecture"
        "pr"
        "prototype"
        "research"
        "retro"
        "setup-matt-pocock-skills"
        "tdd"
        "to-spec"
        "to-tickets"
        "triage"
        "wayfinder"
        "wizard"
        "grilling"
        "grill-me"
        "handoff"
        "teach"
        "to-questionnaire"
        "wait-what"
        "writing-for-agents"
      ];

      # Скиллы вне mattpocock/skills, которые тянутся с upstream напрямую
      fetchedSkills = [
        {
          name = "thermo-nuclear-code-quality-review";
          repo = "cursor/plugins";
          url = "https://raw.githubusercontent.com/cursor/plugins/main/cursor-team-kit/skills/thermo-nuclear-code-quality-review/SKILL.md";
        }
        {
          name = "show-me";
          repo = "humanlayer/skills";
          url = "https://raw.githubusercontent.com/humanlayer/skills/main/plugins/show-me/skills/show-me/SKILL.md";
        }
      ];

    in
    {
      options.programs.harness.localModelUrl = lib.mkOption {
        type = lib.types.str;
        default = "http://127.0.0.1:8085";
        description = "llama.cpp server base URL for agents";
      };

      options.programs.harness.internalGitHost = lib.mkOption {
        type = lib.types.str;
        default = "git.protei.ru";
        description = "Internal git host used by agent MCP servers";
      };

      options.programs.harness.aftVersion = lib.mkOption {
        type = lib.types.str;
        default = "0.59.0";
        description = "aft version shared by pi and opencode, both write the same storage";
      };

      # LSP ownership (ADR-0002): какой сервер владеет языком в каждом агенте.
      # Ключ — aft LSP id из каталога aft v0.59.0; отсутствующий ключ агента
      # = у агента нет LSP для языка. Disabled-лист общего aft-конфига
      # генерируется из ключей: LSP обслуживают нативные экстеншены агентов,
      # не aft.
      options.programs.harness.lspOwnership = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
        default = {
          astro = { };
          bash = { };
          biome = { };
          clangd = { };
          clojure-lsp = { };
          csharp = { };
          dart = { };
          dockerfile = { };
          elixir-ls = { };
          fsharp = { };
          gleam = { };
          go = {
            opencode = "gopls";
            pi = "pi-lsp (gopls)";
          };
          haskell-language-server = { };
          # jdtls-бинарник не установлен, java ни у кого не обслуживается
          jdtls = { };
          julials = { };
          kotlin-ls = { };
          lua-ls = { };
          nixd = {
            opencode = "nixd";
            pi = "pi-lsp (nixd)";
          };
          ocaml-lsp = { };
          oxlint = { };
          php-intelephense = { };
          prisma = { };
          python = {
            opencode = "basedpyright";
            pi = "pi-lsp (pyright)";
          };
          razor = { };
          ruby-lsp = { };
          rust = {
            opencode = "rust-analyzer";
            pi = "pi-lsp (rust-analyzer)";
          };
          sourcekit-lsp = { };
          svelte = { };
          terraform = { };
          texlab = { };
          tinymist = { };
          ty = { };
          typescript = {
            opencode = "typescript-language-server";
            pi = "pi-lsp (typescript-language-server)";
          };
          typescript-native = {
            opencode = "typescript-language-server";
            pi = "pi-lsp (typescript-language-server)";
          };
          vue = { };
          yaml = { };
          zls = { };
        };
        description = "LSP ownership (ADR-0002): aft LSP id -> owning server per agent; keys generate the shared aft config's disabled-LSP list";
      };

      options.programs.harness.codebaseMemory = lib.mkOption {
        type = lib.types.package;
        # non-UI: UI-сборка тянет graph-ui, у которого протух npmDepsHash
        default = inputs.codebase-memory-mcp.packages.${pkgs.stdenv.hostPlatform.system}.default;
        description = "codebase-memory-mcp package shared by pi, opencode and claude-code";
      };

      options.programs.harness.mcpNixos = lib.mkOption {
        type = lib.types.package;
        default = pkgs-unstable.mcp-nixos;
        description = "mcp-nixos package shared by pi, opencode and claude-code";
      };

      options.programs.harness.mcpSearxng = lib.mkOption {
        type = lib.types.package;
        default = pkgs-unstable.mcp-searxng;
        description = "mcp-searxng package shared by pi, opencode and claude-code";
      };

      options.programs.harness.codebaseMemoryArgs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "CLI args for the codebase-memory-mcp server, shared by pi, opencode and claude-code";
      };

      options.programs.harness.codebaseMemoryAutoIndex = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Index new repositories automatically and keep indexes in sync with file changes";
      };

      options.programs.harness.configFiles = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = { };
        internal = true;
        description = "Generated agent configs that the harness-configs flake check parses as JSON";
      };

      options.programs.harness.permissions = lib.mkOption {
        type = lib.types.submodule (
          { ... }:
          {
            options.secretsPatterns = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "*.env"
                "*.env.*"
                "~/.ssh/*"
                "~/.gnupg/*"
                "~/.aws/*"
                "*-credentials.json"
                "*.git-credentials"
                "*serviceAccount*.json"
                "*service-account*.json"
                "~/.azure/*"
                "~/.kube/*"
                "*kubeconfig*"
                "*-secret.yaml"
                "*secrets.yaml"
                "~/.docker/*"
                "*.pem"
                "*.key"
                "*.p12"
                "*.pfx"
                "*.tfstate"
                "*.tfstate.backup"
                "*/.terraform/*"
                "*/.vercel/*"
                "*/.netlify/*"
                "*/.supabase/*"
                "firebase-adminsdk*"
                "*.netrc"
                "*.npmrc"
                "*.pypirc"
                "*dump.sql"
                "*backup.sql"
                "*.dump"
              ];
              description = "Секреты: запрещены на всех инструментах и в bash, в обе стороны";
            };
            options.secretsReason = lib.mkOption {
              type = lib.types.str;
              default = "Секрет: чтение и запись через агента запрещены";
            };
            options.secretsExceptions = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ "*.env.example" ];
              description = "Файлы, совпадающие с secretsPatterns, но не содержащие секретов по определению (.env.example): чтение разрешено (ADR-0008)";
            };
            options.protectedWritePatterns = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "/etc/*"
                "/usr/*"
                "/bin/*"
                "/sbin/*"
                "/boot/*"
                "/root/*"
                "*.bash_history"
                "*.zsh_history"
                "*.node_repl_history"
                "*.bashrc"
                "*.zshrc"
                "*.profile"
                "*.bash_profile"
                "*.lock"
                "*.lockb"
                "*go.sum"
                "*-lock.yaml"
                "*.min.js"
                "*.min.css"
                "*.bundle.js"
                "*.chunk.js"
                "*/dist/*"
                "*/build/*"
                "*/.next/*"
                "*/.nuxt/*"
                "*/.output/*"
                "*/__pycache__/*"
                "*/.venv/*"
                "*/venv/*"
                "*/target/*"
                "~/.pi/*"
                "~/.config/*"
                "~/.agents"
                "~/.agents/*"
              ];
              description = "Только-чтение: чтение разрешено, запись запрещена (декларативно управляемые файлы, артефакты, системные каталоги)";
            };
            options.protectedWriteReason = lib.mkOption {
              type = lib.types.str;
              default = "Путь под управлением (NixOS-конфиг, лок-файл или артефакт сборки): меняй декларативный конфиг, а не файл напрямую";
            };
            options.protectedWriteExceptions = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              # */.venv/bin/*: исполнение интерпретатора из venv — рабочий путь (uc-test-framework
              # AGENTS.md ведёт тесты через .venv/bin/python и банит uv run), защищена запись в site-packages
              default = [
                "~/.pi/agent/skills/*"
                "*/.venv/bin/*"
              ];
              description = "Исключения для protectedWritePatterns: запись разрешена (ADR-0008); store скиллов агента, бинарники venv";
            };
            options.metaFilePatterns = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "~/.claude/*"
                "*CLAUDE.md"
                "*LICENSE"
                "*LICENSE.*"
                "*COPYING"
                "*COPYING.*"
                "*NOTICE"
                "*PATENTS"
                "*README.md"
                "*README.*"
                "*CONTRIBUTING.md"
                "*CHANGELOG.md"
                "*CODE_OF_CONDUCT.md"
                "*SECURITY.md"
                "*/.git/*"
                "*.gitignore"
                "*.gitattributes"
                "*.gitmodules"
                "*/.github/*"
                "*.gitlab-ci.yml"
                "*/.circleci/*"
                "*Jenkinsfile"
                "*.travis.yml"
                "*azure-pipelines.yml"
                "*Dockerfile"
                "*Dockerfile.*"
                "*docker-compose*.yml"
                "*.dockerignore"
              ];
              description = "Мета-файлы репозитория: удаление/перезапись — ask (pi yolo: allow + review log, opencode: prompt), чтение свободно (ADR-0008)";
            };
            options.metaFileReason = lib.mkOption {
              type = lib.types.str;
              default = "Мета-файл проекта: удаление или перезапись только по явной просьбе через пользователя";
            };
            options.bashAllowPatterns = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                "cat *"
                "head *"
                "tail *"
                "ls *"
                "tree *"
                "stat *"
                "file *"
                "wc *"
                "du *"
                "df *"
                "grep *"
                "egrep *"
                "fgrep *"
                "rg *"
                "find *"
                "fd *"
                "diff *"
                "cmp *"
                "comm *"
                "md5sum *"
                "sha1sum *"
                "sha256sum *"
                "shasum *"
                "cksum *"
                "pwd"
                "whoami"
                "id"
                "hostname"
                "uname *"
                "date"
                "uptime"
                "ps *"
                "printenv *"
                "which *"
                "type *"
                "true"
                "git status"
                "git diff *"
                "git log *"
                "git show *"
                "git blame *"
                "git ls-files *"
                "git branch"
                "git branch -d *"
                "git remote -v"
                "git remote show *"
                "git fetch *"
                "git pull *"
                "git add *"
                "git commit *"
                "git switch *"
                "git rev-parse *"
                "git describe *"
                "git tag"
                "nix *"
                "nixfmt *"
                "sleep *"
              ];
              description = "Bash-команды, которые проходят без запроса (read-only и рабочий git-набор)";
            };
            options.bashAskPatterns = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [
                # sudo поднимает пол до ask: привилегированная команда всегда через пользователя
                "sudo *"
                # checkout/restore — ask; checkout -- остаётся deny (см. bashDenyPatterns)
                "git checkout *"
                "git restore *"
              ];
              description = "Явные ask-паттерны (кроме дефолта)";
            };
            options.bashDenyPatterns = lib.mkOption {
              type = lib.types.listOf (
                lib.types.submodule (
                  { ... }:
                  {
                    options.pattern = lib.mkOption { type = lib.types.str; };
                    options.reason = lib.mkOption { type = lib.types.str; };
                  }
                )
              );
              default = [
                {
                  pattern = "rm -rf *";
                  reason = "Рекурсивный rm запрещён (AGENTS.md): удаление делает пользователь";
                }
                {
                  pattern = "rm -fr *";
                  reason = "Рекурсивный rm запрещён (AGENTS.md): удаление делает пользователь";
                }
                {
                  pattern = "rm -r *";
                  reason = "Рекурсивный rm запрещён (AGENTS.md): удаление делает пользователь";
                }
                {
                  pattern = "rm -R *";
                  reason = "Рекурсивный rm запрещён (AGENTS.md): удаление делает пользователь";
                }
                {
                  pattern = "find * -delete *";
                  reason = "find -delete запрещён (AGENTS.md): удаление делает пользователь";
                }
                {
                  pattern = "git checkout -- *";
                  reason = "git checkout -- отбрасывает незакоммиченные изменения: согласуй с пользователем";
                }
                {
                  pattern = "git stash drop *";
                  reason = "Разрушительная git-операция: согласуй с пользователем";
                }
                {
                  pattern = "git stash clear *";
                  reason = "Разрушительная git-операция: согласуй с пользователем";
                }
                {
                  pattern = "git branch -D *";
                  reason = "Принудительное удаление ветки: согласуй с пользователем";
                }
                {
                  pattern = "git reset --hard *";
                  reason = "Отбрасывает изменения: согласуй с пользователем";
                }
                {
                  pattern = "git push -f *";
                  reason = "Force-push перезаписывает удалённую историю: только по явной просьбе";
                }
                {
                  pattern = "git push --force *";
                  reason = "Force-push перезаписывает удалённую историю: только по явной просьбе";
                }
                {
                  pattern = "git push * --force *";
                  reason = "Force-push перезаписывает удалённую историю: только по явной просьбе";
                }
                {
                  pattern = "git push * --delete *";
                  reason = "Удаление удалённой ветки: только по явной просьбе";
                }
                {
                  pattern = "git push * :*";
                  reason = "Удаление удалённой ветки: только по явной просьбе";
                }
                {
                  pattern = "mkfs*";
                  reason = "Форматирование файловой системы";
                }
                {
                  pattern = "dd *of=/dev/*";
                  reason = "Запись в блочное устройство";
                }
                {
                  pattern = "*youtrack.protei.ru*";
                  reason = "YouTrack только чтение: никаких прямых обращений к трекеру из bash. Адрес в тексте другой команды — данные, а не запрос: положи текст в файл и передай через glab api --input";
                }
                {
                  pattern = "*youtrackmcp*";
                  reason = "YouTrack только чтение: доступ к эндпоинту трекера в обход read-only MCP";
                }
                {
                  pattern = "*youtrack-token*";
                  reason = "YouTrack только чтение: работа с токеном трекера из bash";
                }
                {
                  pattern = "*youtrack/token*";
                  reason = "YouTrack только чтение: работа с токеном трекера из bash";
                }
                {
                  pattern = "*YOUTRACK_URL*";
                  reason = "YouTrack только чтение: запрос к трекеру через переменные окружения в обход read-only MCP";
                }
                {
                  pattern = "*YOUTRACK_TOKEN*";
                  reason = "YouTrack только чтение: токен трекера из окружения в обход read-only MCP";
                }
              ]
              # Чужой репозиторий — не наша работа: правим только свой home, чужое читаем
              # через GitLab MCP (get_*/list_*/search_*). Ссылка на чужой проект закрыта целиком:
              # запрет по одному написанию метода обходится другим (`--method` после URL, `--method=`,
              # `-XPOST`, неявный POST из `-f`/`--input`). Свой `raimguzhinov/home` под шаблоны не попадает.
              # shortcut: проект, адресованный числовым id вместо пути, и `git push` в
              # чужой remote шаблоны не ловят — перейти на разбор аргументов, когда появятся.
              ++
                map
                  (pattern: {
                    inherit pattern;
                    reason = "Чужой репозиторий: чтение — GitLab MCP (get_*/list_*/search_*), правки — только в своём home";
                  })
                  (
                    lib.concatMap
                      (namespace: [
                        "*projects/${namespace}%2F*"
                        "*projects/${namespace}%2f*"
                        "*-R ${namespace}/*"
                        "*--repo ${namespace}/*"
                        "*--repo=${namespace}/*"
                      ])
                      [
                        "uc"
                        "packages"
                        "qa-stuff"
                        "devqa-team"
                        "distribution"
                      ]
                  );
              description = "Bash-команды, которые запрещены (deny с причиной)";
            };
          }
        );
        description = "Shared operation classification (ADR-0006)";
      };

      config = {
        home.packages = [
          config.programs.harness.codebaseMemory
        ];

        # Наши скиллы, вне списка mattpocock/skills: skills их не трогает
        home.file.".agents/skills/skills-faq/SKILL.md".text = ''
          ---
          name: skills-faq
          description: FAQ on Matt Pocock's skills from the aihero.dev docs. Use when asking how or why a skill is designed the way it is, or what changed in the skills recently.
          disable-model-invocation: true
          ---

          # Skills FAQ

          The docs at https://www.aihero.dev/skills are the source of truth for how and why Matt's skills work. The local `~/.agents/skills/<name>/SKILL.md` says what a skill does; the docs add the design, the alternatives considered, and examples.

          ## Read

          Fetch with `curl -fsSL <url>`. Every doc page has a markdown twin: the site links `skills-<name>`, fetch `skills-<name>.md` (append `.md` to any doc link you find on the pages).

          - `https://www.aihero.dev/skills.md` — the overview: the skill set by category, install, the changelog.
          - `https://www.aihero.dev/skills-<name>.md` — one page per skill.

          Each page carries `updatedAt` in its frontmatter; quote it if the answer may already be stale.

          ## Route

          - what does /x do, how to run it → local `~/.agents/skills/x/SKILL.md`
          - why is /x designed this way, what was considered → `skills-<name>.md`
          - what's new → the changelog on `skills.md`, then the changelog page it links
          - which skill fits my situation → `/ask-matt`
        '';

        # Одна команда на каждый switch: обновляет скиллы и пересоздаёт
        # симлинки. pi и opencode читают store нативно, claude-code получает
        # пер-скилловые симлинки в ~/.claude/skills
        home.activation.updateAgentSkills = /* bash */ ''
          set -euo pipefail
          log() { printf '[harness] %s\n' "$*" >&2; }
          export PATH="${
            lib.makeBinPath [
              pkgs.nodejs
              pkgs.git
              pkgs.coreutils
            ]
          }:$PATH"
          if DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 "${pkgs.coreutils}/bin/timeout" 300s \
            ${lib.getExe llm-agents.skills} add mattpocock/skills -g -a pi -a claude-code -y -s ${lib.escapeShellArgs mattpocockSkills} >/dev/null 2>&1; then
            log "Updated mattpocock/skills in ~/.agents/skills"
          else
            log "WARNING: skills add mattpocock/skills failed (no network?), keeping installed skills"
          fi
        '';

        # Скиллы по одному URL: fetch в activation, не в деривации, чтобы не
        # кэшироваться в store и всегда тянуть свежий upstream. Имя hook'а
        # алфавитно после updateAgentSkills, чтобы идти после skills add
        home.activation.updateFetchedSkills = /* bash */ ''
          set -euo pipefail
          log() { printf '[harness] %s\n' "$*" >&2; }
          export PATH="${
            lib.makeBinPath [
              pkgs.curl
              pkgs.coreutils
            ]
          }:$PATH"
          mkdir -p "$HOME/.claude/skills"
          ${lib.concatMapStrings (skill: /* bash */ ''
            skill_dir="$HOME/.agents/skills/${skill.name}"
            tmp=$(mktemp)
            if "${pkgs.coreutils}/bin/timeout" 60s "${pkgs.curl}/bin/curl" -fsSL "${skill.url}" -o "$tmp"; then
              if [[ -f "$skill_dir/SKILL.md" ]] && cmp -s "$tmp" "$skill_dir/SKILL.md"; then
                rm -f "$tmp"
                log "${skill.name} skill is up to date"
              else
                mkdir -p "$skill_dir"
                mv "$tmp" "$skill_dir/SKILL.md"
                log "Updated ${skill.name} skill from ${skill.repo}"
              fi
            else
              rm -f "$tmp"
              log "WARNING: could not fetch ${skill.name} skill (no network?), keeping installed"
            fi
            ln -sfn "$skill_dir" "$HOME/.claude/skills/${skill.name}" \
              || log "WARNING: could not link ${skill.name} into ~/.claude/skills"
          '') fetchedSkills}
        '';

        # Симлинк для claude-code: pi и opencode читают ~/.agents/skills
        # нативно, skills свой скилл не линкует. Имя после updateFetchedSkills,
        # чтобы идти после skills add
        home.activation.updateLocalSkillSymlinks = /* bash */ ''
          set -euo pipefail
          mkdir -p "$HOME/.claude/skills"
          ln -sfn "$HOME/.agents/skills/skills-faq" "$HOME/.claude/skills/skills-faq"
        '';

        # auto_index не имеет ни env, ни JSON-ключа (только SQLite _config.db),
        # ставится CLI. Конфликт с живым демоном другой версии не должен ронять activation
        home.activation.codebaseMemoryConfig = /* bash */ ''
          set -uo pipefail
          log() { printf '[harness] %s\n' "$*" >&2; }
          for setting in auto_index=${lib.boolToString config.programs.harness.codebaseMemoryAutoIndex} auto_watch=${lib.boolToString config.programs.harness.codebaseMemoryAutoIndex} watcher_enabled=${lib.boolToString config.programs.harness.codebaseMemoryAutoIndex}; do
            if "${lib.getExe config.programs.harness.codebaseMemory}" config set "''${setting%%=*}" "''${setting#*=}"; then
              log "codebase-memory-mcp: $setting"
            else
              log "WARNING: could not set codebase-memory-mcp ''${setting%%=*} (conflicting daemon?), will retry next activation"
            fi
          done
        '';
      };
    };
}
