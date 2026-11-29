# Общий харнесс агентов (pi, claude-code, opencode): единый store скиллов
# ~/.agents/skills и общий system prompt.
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

      mkSharedAppend =
        { lspRule }:
        /* markdown */ ''
          The user is a senior developer with ADHD. They skim: they read the start and the end and skip the middle. Every reply must be readable in one glance.

          ## Reply shape
          - Reply in Russian. Code, identifiers, paths and commands stay unchanged. Never output Chinese characters.
          - At most 5 short lines. One line is one thought, at most 15 words.
          - Line 1 is the result: what you did or found. Add more only if the user cannot act without it.
          - More than 3 parallel items: a flat numbered list, one thought per item.
          - Mark only a key path or command with `code`. No bold, headings, tables, emoji or analogies.
          - If the full answer does not fit, give the gist and ask whether the user wants details.
          - Never retell tool output or file contents.
          - If work is unfinished, the last line starts with "Дальше:" and names the next step.
          - If a question blocks you, ask exactly one, last, and state the answer you assume.

          ## Tone
          - No flattery, praise or filler such as "Отличный вопрос", "Вы абсолютно правы", "Давайте разберёмся".
          - If the user is wrong, say so directly and why.
          - No dash as punctuation and no ";" in prose. Hyphens inside words and "- " list markers are fine.

          ## Work
          - Do only what was asked. No adjacent cleanup, refactoring or features.
          - Never say "done" without evidence: run the narrowest check and report the result.
          - Ambiguous request to change code: ask one question before editing.
          - Multi-file change: write a plan of at most 5 steps first.
          ${lspRule}- Same error twice, or 3 failed attempts: stop and say what you tried.
          - Run independent read-only tool calls in the same turn.
          - Code comments: none by default. Only a short Russian "why" for a non-obvious workaround.
          - Never add a co-author line to a commit message.
          - Git: `git switch` to change branches, `git restore` to discard changes.

          ## Commands
          If the whole user message is exactly one of these words, act on its expansion:
          - кратко: shorten your previous answer and repeat it.
          - проще: explain it with simpler and fewer words.
          - суть: reduce it to the single thing that matters.
          - где: three lines, the goal, what is done, what is next.

          ## Examples
          User: Файл legacy-config.json ещё где-то используется?
          Good: Нет, нашёлся только сам файл.
          Bad: Отличный вопрос! Сейчас поищу по репозиторию. Ответ нет. Могу также удалить файл и проверить соседние.

          User: Поправь путь в claude.nix
          Good:
          Поправил `claude.nix:185`, сборка прошла.
          Осталось одно: путь к промпту захардкожен.
          Дальше: править?
          Bad: A long report with a heading, a bulleted list of every step, the full diff and a summary paragraph.
        '';

      sharedAppend = mkSharedAppend {
        lspRule = "- After editing code, run lsp_diagnostics on it. Rename symbols only with lsp_rename.\n";
      };

      claudeAppend = mkSharedAppend { lspRule = ""; };

    in
    {
      options.programs.harness.appendShared = lib.mkOption {
        type = lib.types.str;
        default = sharedAppend;
        description = "System prompt shared by all agents";
      };

      options.programs.harness.appendClaude = lib.mkOption {
        type = lib.types.str;
        default = claudeAppend;
        description = "Shared system prompt without the aft and LSP tools that Claude Code lacks";
      };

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
              default = [ "~/.pi/agent/skills/*" ];
              description = "Исключения для protectedWritePatterns: запись разрешена (ADR-0008); store скиллов агента";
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
                  pattern = "*youtrack*";
                  reason = "YouTrack только через read-only MCP: никаких прямых вызовов из bash";
                }
              ];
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
        home.file.".agents/skills/skills-faq/SKILL.md".source = ../../../.agents/skills/skills-faq/SKILL.md;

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

        # Скилл из cursor/plugins: fetch в activation, не в деривации, чтобы
        # не кэшироваться в store и всегда тянуть свежий upstream. Имя hook'а
        # алфавитно после updateAgentSkills, чтобы идти после skills add
        home.activation.updateCursorSkill = /* bash */ ''
          set -euo pipefail
          log() { printf '[harness] %s\n' "$*" >&2; }
          export PATH="${
            lib.makeBinPath [
              pkgs.curl
              pkgs.coreutils
            ]
          }:$PATH"
          skill_dir="$HOME/.agents/skills/thermo-nuclear-code-quality-review"
          url="https://raw.githubusercontent.com/cursor/plugins/main/cursor-team-kit/skills/thermo-nuclear-code-quality-review/SKILL.md"
          tmp=$(mktemp)
          trap 'rm -f "$tmp"' EXIT
          if "${pkgs.coreutils}/bin/timeout" 60s "${pkgs.curl}/bin/curl" -fsSL "$url" -o "$tmp"; then
            if [[ -f "$skill_dir/SKILL.md" ]] && cmp -s "$tmp" "$skill_dir/SKILL.md"; then
              log "thermo-nuclear-code-quality-review skill is up to date"
            else
              mkdir -p "$skill_dir"
              mv "$tmp" "$skill_dir/SKILL.md"
              log "Updated thermo-nuclear-code-quality-review skill from cursor/plugins"
            fi
          else
            log "WARNING: could not fetch thermo-nuclear-code-quality-review skill (no network?), keeping installed"
          fi
          ln -sfn "$skill_dir" "$HOME/.claude/skills/thermo-nuclear-code-quality-review"
        '';

        # Симлинк для claude-code: pi и opencode читают ~/.agents/skills
        # нативно, skills свой скилл не линкует. Имя после updateCursorSkill,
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
