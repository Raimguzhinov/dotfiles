# pi харнесс, шпаргалка: что за чем и когда использовать
#
# Запуск
#   pi              сам агент (эта конфигурация)
#   pi-acp          ACP-адаптер
#
# Задача: просто попросить: агент правит и кратко отчитывается. Обязательных
# ритуалов нет; цикл работы задают скиллы Мэтта, проверки — из практики репо
#
# Субагенты (pi-subagents: subagent / runs / bg_wait / /subagent-cost; wake=steer, followUp отложен — ADR-0012)
#   встроенные     scout, researcher, worker, reviewer, oracle, delegate, evidence-auditor
#   свои (pi.nix)  worker, commit-time-estimator
#
# Скиллы (~/.agents/skills, общий для всех агентов магазин,
#   обновляется harness.nix при каждом switch, вызов /skill:<имя>)
#   engineering: ask-matt, codebase-design, code-review, diagnosing-bugs,
#   domain-modeling, grill-with-docs, implement, implement-spec,
#   improve-codebase-architecture, pr, prototype, research, retro,
#   setup-matt-pocock-skills, tdd, to-spec, to-tickets, triage, wayfinder, wizard
#   productivity: grilling, grill-me, handoff, teach, to-questionnaire,
#   wait-what, writing-for-agents
#
# MCP (mcp.json)
#   youtrack        Protei YouTrack: поиск и чтение тикетов
#   gitlab          Protei GitLab: проекты, MR, пайплайны
#   rag             база знаний Protei (LightRAG)
#   searxng         веб-поиск и чтение URL
#   postgres        локальная uc-база, read-only
#   gh_grep         поиск кода по публичным GitHub-репозиториям
#   chrome_devtools живой Chromium: страницы, консоль, сеть, скриншоты
#   playwright      автоматизация браузера: снимки, клики, формы (системный Chromium)
#   codebase_memory граф знаний индексируемых репозиториев
#   nixos           пакеты, опции NixOS/Home Manager/nix-darwin, версии nixpkgs
#   uc_dev
#   context7        актуальные доки библиотек: resolve-library-id + query-docs
#
# npm-экстеншены (источники встроенных инструментов)
#   aft-pi            aft_search / aft_outline / aft_zoom / codemode
#   pi-lsp-extension  lsp_* (Python/pyright, Nix/nixd, TypeScript, Go/gopls, Rust/rust-analyzer)
#   rpiv-todo         todo (план многошаговой работы)
#   pi-subagents  делегирование + fan-out: subagent / runs / bg_wait / /subagent-cost
#   pi-add-dir, @gotgenes/pi-permission-system, pi-fff
#
# Карта файла (секции в порядке следования)
#   piExtensionDeps      npm-экстеншены и их версии
#   piExtensionsLock     package-lock экстеншенов
#   mkPiExtensions       сборка экстеншенов в store, патчи upstream
#   modelsConfig         модели Protei (id, reasoning, API-ключ)
#   mcpConfig            MCP-серверы
#   settingsSeed         seed settings.json (пути экстеншенов в store)
#   permissionConfig     конфиг @gotgenes/pi-permission-system (ADR-0006)
#   keybindingsOverrides маппинги клавиш
#   aftConfig            конфиг aft (lsp.disabled из lspOwnership harness.nix)
#   proteiAutoFile       protei-auto.ts (вирт. модели + кастомный footer)
#   piStats / piEval     статистика сессий / eval-харнес
#   forkPaneFile         /fork-pane: форк текущей сессии в соседнюю панель herdr или herdr-app
#   bashGuardSource      bash-guard.ts source (pre-execution блок bash code-search/read)
#   piCompactionRetrySource  pi-compaction-retry.ts (повтор компакции после потолка генерации)
#   home.file            конфиги в ~/.pi и ~/.config/cortexkit
#   home.activation      merge settings.json (setupPi)
#
{ lib, ... }:
let
  piExtensionDeps = {
    "@cortexkit/aft-pi" = "0.59.0";
    "@dietrichgebert/ponytail" = "5.3.3";
    "@gotgenes/pi-permission-system" = "40.3.0";
    "@juicesharp/rpiv-todo" = "2.12.0";
    "pi-add-dir" = "1.3.1";
    "pi-fff" = "0.1.13";
    "pi-lsp-extension" = "1.4.0";
    "pi-queue-steer-factory" = "0.17.17";
    "pi-subagents" = "0.90.0";
  };

  piExtensionsLock = {
    "node_modules/@cortexkit/aft-bridge" = {
      version = "0.59.0";
      integrity = "sha512-RFmIQ6+R5tM0Mxbt3kQsKF5YoERAx90SyyVJ4MK1yXzllShA9mclUg+5NFCnzmM3tiewpTUUqFpDqDCskYPxTQ==";
      dependencies = {
        "@cortexkit/subc-client" = "^0.20.0";
        "undici" = "^7.25.0";
      };
    };
    "node_modules/@cortexkit/aft-linux-x64" = {
      version = "0.59.0";
      integrity = "sha512-zbt9EL2rmC5ca+5evghb7AoxaXUPkIDVLQmR7aE6VKA1NKT7gNhO/g1FEnX315CLmpWtGnwZeO1qpZvKSfRrvg==";
      dependencies = { };
      optional = true;
    };
    "node_modules/@cortexkit/aft-pi" = {
      version = "0.59.0";
      integrity = "sha512-0fxDsNi59RvJC5QIYsQWEU8Yn+JbyBL8b0DxNIrMPp7IBqBHziMZ6DwETCPBp2LA7w2PIZ07n2fl2ZOUzXZMLg==";
      dependencies = {
        "@cortexkit/aft-bridge" = "0.59.0";
        "comment-json" = "^5.0.0";
        "diff" = "^8.0.4";
        "zod" = "^4.4.3";
      };
      optionalDependencies = {
        "@cortexkit/aft-linux-x64" = "0.59.0";
      };
    };
    "node_modules/@cortexkit/subc-client" = {
      version = "0.20.0";
      integrity = "sha512-nH0A6QFFYD/ac7cDfUX9fL9jRWK/XjKz84IDFlUu5Rq1cvqYML3l/iY9RduT0lLTMbvcnmawT9v9NqbxlDvE5w==";
      dependencies = { };
    };
    "node_modules/@dietrichgebert/ponytail" = {
      version = "5.3.3";
      integrity = "sha512-Gq0ESMi1ZkcY+dvH1dyhOzR3+pYQ/LGW39E4dExcCzhaLe1AMPE43sPrW/JbEiaC986dUWeSzs97WfTABLkdDg==";
      dependencies = { };
    };
    "node_modules/@ff-labs/fff-bin-linux-x64-gnu" = {
      version = "0.9.6";
      integrity = "sha512-OdROw237Ne7qy3HbTB78eovQMusccJ0PhRNAB6AmFuo+MiAzi1AdYs9iTAPYHqEH3uwEu0fdVFo9GTZcdnm03g==";
      dependencies = { };
      optional = true;
    };
    "node_modules/@ff-labs/fff-node" = {
      version = "0.9.6";
      integrity = "sha512-2LbHJjwW/7vOLh1lSv0ipzA9Du5+LatUGiumQFaO9IcjMT8YgpmrCp/RRMyInsG0iBIX6A0WSxgei8qOFJLlNw==";
      dependencies = {
        "ffi-rs" = "^1.0.0";
      };
      optionalDependencies = {
        "@ff-labs/fff-bin-linux-x64-gnu" = "0.9.6";
      };
    };
    "node_modules/@gotgenes/pi-permission-system" = {
      version = "40.3.0";
      integrity = "sha512-B3iAs1YOnyUdeh66P40+YEJ0G3WBFsEpJAtXv/pY0CyhpIoErCoLBNKN2Sx9+Cg3VXmGMC1h/3T7r+b0d97oVg==";
      dependencies = {
        "tree-sitter-bash" = "^0.25.1";
        "web-tree-sitter" = "^0.26.9";
        "zod" = "^4.4.3";
      };
    };
    "node_modules/@js-temporal/polyfill" = {
      version = "0.5.1";
      integrity = "sha512-hloP58zRVCRSpgDxmqCWJNlizAlUgJFqG2ypq79DCvyv9tHjRYMDOcPFjzfl/A1/YxDvRCZz8wvZvmapQnKwFQ==";
      dependencies = {
        "jsbi" = "^4.3.0";
      };
    };
    "node_modules/@juicesharp/rpiv-config" = {
      version = "2.16.0";
      integrity = "sha512-T4nN/hlBYhPABUZubxDUj6nW0i+aRBjagHy3GmqJcEzHVpnLMR32V7EDDAwV7d98nmOkcuSdQi7RZPtMwt6VpA==";
      dependencies = { };
    };
    "node_modules/@juicesharp/rpiv-todo" = {
      version = "2.12.0";
      integrity = "sha512-bTILerGqMGrWMUkahHzXTuYa4iPkRX/LTl12HPppcCdPg7pGwrC1K7/ZtPfp7Xi4cXzqEoyZpeUM6IA8y5gtEQ==";
      dependencies = {
        "@juicesharp/rpiv-config" = "^2.12.0";
      };
    };
    "node_modules/@yuuang/ffi-rs-linux-x64-gnu" = {
      version = "1.3.7";
      integrity = "sha512-upEz1Q98T51x2In872fsjgHCJbE3e8r9JxhJD+5NvSMk6BpieYWRodTbsMxV6oKWmfl12loKwF2j4OBSWKl0lA==";
      dependencies = { };
      optional = true;
    };
    "node_modules/acorn" = {
      version = "8.18.0";
      integrity = "sha512-lGq+9yr1/GuAWaVYIHRjvvySG5/4VfKIvC8EWxStPdcDh/Ka7FG3twP6v4d5BkravUilhIAsG4Qj83t02LWUPQ==";
      dependencies = { };
    };
    "node_modules/array-timsort" = {
      version = "1.0.3";
      integrity = "sha512-/+3GRL7dDAGEfM6TseQk/U+mi18TU2Ms9I3UlLdUMhz2hbvGNTKdj9xniwXfUqgYhHxRx0+8UnKkvlNwVU+cWQ==";
      dependencies = { };
    };
    "node_modules/better-result" = {
      version = "2.10.0";
      integrity = "sha512-oQhh0y1qo2/ZKdAAEvHZAqKKiHOFU5k/bW96fE2ScgQOVkJRiHwB+nOS1SgFsYqRlxMDWvefXi9Q3px7QvgNDw==";
      dependencies = { };
    };
    "node_modules/comment-json" = {
      version = "5.0.0";
      integrity = "sha512-uiqLcOiVDJtBP8WGkZHEP+FZIhTzP1dxvn59EfoYUi9gqupjrBWVQkO2atDrbnKPwLeotFYDsuNb26uBMqB+hw==";
      dependencies = {
        "array-timsort" = "^1.0.3";
        "esprima" = "^4.0.1";
      };
    };
    "node_modules/diff" = {
      version = "8.0.4";
      integrity = "sha512-DPi0FmjiSU5EvQV0++GFDOJ9ASQUVFh5kD+OzOnYdi7n3Wpm9hWWGfB/O2blfHcMVTL5WkQXSnRiK9makhrcnw==";
      dependencies = { };
    };
    "node_modules/esprima" = {
      version = "4.0.1";
      integrity = "sha512-eGuFFw7Upda+g4p+QHvnW0RyTX/SVeJBDM/gCtMARO0cLuT2HcEKnTPvhjV6aGeqrCB/sbNop0Kszm0jsaWU4A==";
      dependencies = { };
    };
    "node_modules/ffi-rs" = {
      version = "1.3.7";
      integrity = "sha512-5MMZQS2t/6f/ec3sx0f51gBcKGZPGfolPAW04lvLOSYnr7gmOKs8YzH1Rh+34WGO+VtcgcTuxaUUoJLcR4Tirg==";
      dependencies = { };
      optionalDependencies = {
        "@yuuang/ffi-rs-linux-x64-gnu" = "1.3.7";
      };
    };
    "node_modules/jiti" = {
      version = "2.7.0";
      integrity = "sha512-AC/7JofJvZGrrneWNaEnJeOLUx+JlGt7tNa0wZiRPT4MY1wmfKjt2+6O2p2uz2+skll8OZZmJMNqeke7kKbNgQ==";
      dependencies = { };
    };
    "node_modules/jsbi" = {
      version = "4.3.2";
      integrity = "sha512-9fqMSQbhJykSeii05nxKl4m6Eqn2P6rOlYiS+C5Dr/HPIU/7yZxu5qzbs40tgaFORiw2Amd0mirjxatXYMkIew==";
      dependencies = { };
    };
    "node_modules/node-addon-api" = {
      version = "8.9.2";
      integrity = "sha512-VijLXbi3UACN69I0JVXJsX4tjACjNoQDgv2gTF6sx2wWEi8tkSg2eX8p5gSIFi8z2+DL3oHmY6OyKce38SDolg==";
      dependencies = { };
    };
    "node_modules/node-gyp-build" = {
      version = "4.8.4";
      integrity = "sha512-LA4ZjwlnUblHVgq0oBF3Jl/6h/Nvs5fzBLwdEF4nuxnFdsfajde4WfxtJr3CaiH+F6ewcIB/q4jQ4UzPyid+CQ==";
      dependencies = { };
    };
    "node_modules/pi-add-dir" = {
      version = "1.3.1";
      integrity = "sha512-y1kLHZEgP9xkBY2PeaVhrIntJTf0mSBCOPVfzzdjiJi03mkNcqcTouDLtmLXm5aOwNl5WCjR6Kw5eaMnj2kE2g==";
      dependencies = { };
    };
    "node_modules/pi-fff" = {
      version = "0.1.13";
      integrity = "sha512-poQ+jTGu6cqmWI0Xq/WlSmhTTisieUT7tYhqzUbeUM5FRYioo2tKOsYY+lHA6s+Bmj9zXRiDbljdsR9Hmv2C1g==";
      dependencies = {
        "@ff-labs/fff-node" = "^0.9.4";
        "better-result" = "^2.8.2";
      };
    };
    "node_modules/pi-lsp-extension" = {
      version = "1.4.0";
      integrity = "sha512-FOwGIivoZt5YfVY/LGqQZf4+wPXT+73loKOQ3Lu6zeG2UAPCxelHT21zXG/qCVD32epq8FymH9dJ8EnotXkv4Q==";
      dependencies = {
        "tree-sitter-wasms" = "^0.1.13";
        "vscode-languageserver-protocol" = "^3.17.5";
        "web-tree-sitter" = "^0.24.7";
      };
    };
    "node_modules/pi-lsp-extension/node_modules/web-tree-sitter" = {
      version = "0.24.7";
      integrity = "sha512-CdC/TqVFbXqR+C51v38hv6wOPatKEUGxa39scAeFSm98wIhZxAYonhRQPSMmfZ2w7JDI0zQDdzdmgtNk06/krQ==";
      dependencies = { };
    };
    "node_modules/pi-queue-steer-factory" = {
      version = "0.17.17";
      integrity = "sha512-Tq9xNaW/WfAnGhu8PupFx6JPJh3iIM2xRcEcPi1PjWvIW1P7qa9CihwiXfNTMRj2okk9/hdoVsv6D9l1w20qaQ==";
      dependencies = { };
    };
    "node_modules/pi-subagents" = {
      version = "0.90.0";
      integrity = "sha512-C8fc4uXluFCiE9GhTlepSeYPOCZ44v4DfUMa8KTy7DS/6YKGay+ap96d7BzenlkUlM17dnlLUtbB5DlDJOMJ5Q==";
      dependencies = {
        "@js-temporal/polyfill" = "0.5.1";
        "acorn" = "8.18.0";
        "jiti" = "2.7.0";
        "undici" = "8.12.4";
        "yaml" = "2.8.3";
      };
    };
    "node_modules/pi-subagents/node_modules/undici" = {
      version = "8.12.4";
      integrity = "sha512-8Mx+uNKKER2bA4AdtedkqRbwUCIJFr2nJckXRe5yrDqzePqwLP7VNcctN8/XdmDSbF7mS+jJKIszlL+vbam1VA==";
      dependencies = { };
    };
    "node_modules/tree-sitter-bash" = {
      version = "0.25.1";
      integrity = "sha512-7hMytuYIMoXOq24yRulgIxthE9YmggZIOHCyPTTuJcu6EU54tYD+4G39cUb28kxC6jMf/AbPfWGLQtgPTdh3xw==";
      dependencies = {
        "node-addon-api" = "^8.2.1";
        "node-gyp-build" = "^4.8.2";
      };
    };
    "node_modules/tree-sitter-wasms" = {
      version = "0.1.13";
      integrity = "sha512-wT+cR6DwaIz80/vho3AvSF0N4txuNx/5bcRKoXouOfClpxh/qqrF4URNLQXbbt8MaAxeksZcZd1j8gcGjc+QxQ==";
      dependencies = {
        "tree-sitter-wasms" = "^0.1.11";
      };
    };
    "node_modules/undici" = {
      version = "7.30.5";
      integrity = "sha512-i3Q7zyqV+qOwVSWUtILr0mXTQt0oUevFobbyCKiQ2MZKgYufbel4+RtdTcfvFt89g0kIaLkTzuYsNZNrUNnwHA==";
      dependencies = { };
    };
    "node_modules/vscode-jsonrpc" = {
      version = "10.0.2";
      integrity = "sha512-U6K7wa1t8jTZf7eoHJLKSNdHE0oi9r/+/4TSXWPSLQ2FSQVMYLR5TvzQHrYjwW/lLjq0eTm+pi8vWz4jSV7o4w==";
      dependencies = { };
    };
    "node_modules/vscode-languageserver-protocol" = {
      version = "3.18.7";
      integrity = "sha512-5oItSZDTTehe0zXzwJCFUMso6RfUb2FWVTFfQxAesV3nTbkY1hjW3O6q8872M9TACEXFcALaU5xU37sGudYI8g==";
      dependencies = {
        "vscode-jsonrpc" = "10.0.2";
        "vscode-languageserver-types" = "3.18.6";
      };
    };
    "node_modules/vscode-languageserver-types" = {
      version = "3.18.6";
      integrity = "sha512-DEDtik4YupS+nOg4JxqJ2H5ec/m4tTD9a5mGcBVGYkQKZQo1AIF3ZToiP8+A0kUzyhyqX5dMnPDEnhtmzts7GA==";
      dependencies = { };
    };
    "node_modules/web-tree-sitter" = {
      version = "0.26.13";
      integrity = "sha512-5bUZ7vbQ1kcondet96wzP974+JfCZDeQ7bTpacICm2nnvHpa5cO0ByRsoMcAhUP+743vpkb4m0BFlVSm+Ye9VA==";
      dependencies = { };
    };
    "node_modules/yaml" = {
      version = "2.8.3";
      integrity = "sha512-AvbaCLOO2Otw/lW5bmh9d/WEdcDFdQp2Z2ZUH3pX9U2ihyUY0nvLv7J6TrWowklRGPYbB/IuIMfYgxaCPg5Bpg==";
      dependencies = { };
    };
    "node_modules/zod" = {
      version = "4.6.7";
      integrity = "sha512-g8W2D2kU6a8untc053fX1uVBKzM7yqAxW/3zwk83+6RyF2+SKOuV+c0wBDhUwzV1PaGapmZH+rmcUzPf+3CGwg==";
      dependencies = { };
    };
  };

  mkPiExtensions =
    {
      buildNpmPackage,
      linkFarm,
      writeText,
    }:
    let
      manifest = {
        name = "pi-extensions";
        version = "0";
        dependencies = piExtensionDeps;
      };
      registryUrl =
        path: version:
        let
          name = lib.last (lib.splitString "node_modules/" path);
        in
        "https://registry.npmjs.org/${name}/-/${baseNameOf name}-${version}.tgz";
    in
    buildNpmPackage {
      pname = manifest.name;
      inherit (manifest) version;
      src = linkFarm "pi-extensions-src" {
        "package.json" = writeText "package.json" (builtins.toJSON manifest);
        "package-lock.json" = writeText "package-lock.json" (
          builtins.toJSON {
            inherit (manifest) name version;
            lockfileVersion = 3;
            requires = true;
            packages = {
              "" = manifest;
            }
            // lib.mapAttrs (
              path: entry: entry // { resolved = registryUrl path entry.version; }
            ) piExtensionsLock;
          }
        );
      };
      npmDepsHash = "sha256-30UvkhTyOFN+WFdyEfiPUtfyU4Fer3phmNushjHXCF8=";
      npmFlags = [ "--legacy-peer-deps" ];
      dontNpmBuild = true;

      postConfigure = ''
        substituteInPlace node_modules/pi-fff/src/fff-runtime.ts \
          --replace-fail 'async findFiles(request: FindFilesRequest): Promise<FindFilesResult> {' 'async searchPathCandidates(query: string, limit = DEFAULT_FILE_CANDIDATE_LIMIT): Promise<AppResult<FffFileCandidate[], RuntimeInitializationError | FinderOperationError>> { const finderResult = await this.ensure(); if (finderResult.isErr()) return propagateError(finderResult); const normalizedQuery = normalizePathQuery(query); if (!normalizedQuery) return Result.ok([]); const search = safeFinderCall("mixedSearch", () => finderResult.value.mixedSearch(normalizedQuery, { pageSize: Math.max(limit, DEFAULT_FILE_CANDIDATE_LIMIT) })); if (search.isErr()) return propagateError(search); return Result.ok(search.value.items.slice(0, limit).map((entry, index) => normalizeCandidate(entry.item as FileItem, search.value.scores[index]))); } async findFiles(request: FindFilesRequest): Promise<FindFilesResult> {'
        substituteInPlace node_modules/pi-fff/src/editor.ts \
          --replace-fail 'this.runtime.searchFileCandidates(rawQuery, MAX_RESULTS)' 'this.runtime.searchPathCandidates(rawQuery, MAX_RESULTS)'
        # pi-queue-steer-factory: дефолт плагина, кроме: в редакторе строки
        # alt+left/right — переход по словам, смена lane — Alt+T (он же в
        # подсказке с переводом lanes); Enter на лету — follow-up (дозаправка
        # после запуска), а не steer (вмешательство в текущий)
        substituteInPlace node_modules/pi-queue-steer-factory/index.ts \
          --replace-fail 'return matchesKey(data, arrow) && !matchesKey(data, wordAlias);' 'return false; // patch: alt+left/right stay word navigation' \
          --replace-fail 'if (event.streamingBehavior === "steer") queue.enqueueSteer(event.text, event.images);' 'if (event.streamingBehavior === "steer") queue.enqueue("followUp", event.text, event.images); // patch: Enter on the fly is follow-up, not steer'
        substituteInPlace node_modules/pi-queue-steer-factory/timeline-render.ts \
          --replace-fail '`''${OUTDENT_ROW_KEY} outdent to follow-up · ''${INDENT_ROW_KEY} indent to steer`' '`''${TOGGLE_LANE_KEY}: steer=вмешательство · follow-up=дозаправка`' \
          --replace-fail '`indents to steering on save · ''${OUTDENT_ROW_KEY} undoes`' '`indents to steering on save · ''${TOGGLE_LANE_KEY} undoes`' \
          --replace-fail '`outdents to follow-up on save · ''${INDENT_ROW_KEY} undoes`' '`outdents to follow-up on save · ''${TOGGLE_LANE_KEY} undoes`'
        substituteInPlace node_modules/pi-lsp-extension/dist/index.js \
          --replace-fail '".php": "php"' '".php": "php", ".nix": "nix"' \
          --replace-fail 'java: { command: "jdtls", args: [] }' 'java: { command: "jdtls", args: [] }, nix: { command: "nixd", args: [] }' \
          --replace-fail 'if (!existsSync3(configPath)) return null;' 'if (!existsSync3(configPath)) { const autoStart = [...new Set([["go.mod", "go"], ["Cargo.toml", "rust"], ["flake.nix", "nix"], ["default.nix", "nix"], ["shell.nix", "nix"], ["tsconfig.json", "typescript"], ["package.json", "typescript"], ["pyproject.toml", "python"], ["setup.py", "python"], ["requirements.txt", "python"]].filter(([marker]) => existsSync3(join2(dir, marker))).map(([, lang]) => lang))]; return autoStart.length > 0 ? { autoStart } : null; }'
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -r node_modules "$out/"
        runHook postInstall
      '';
    };

  bashGuardSource = /* typescript */ ''
    import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
    import { homedir } from "node:os";
    import { resolve, sep } from "node:path";

    const BANNED = new Set(["grep", "egrep", "fgrep", "rg", "find", "cat", "sed", "head", "tail"]);
    const VALUE_SHORT: Record<string, string> = {
      grep: "ABCDefgjmmtTu",
      egrep: "ABCDefgjmmtTu",
      fgrep: "ABCDefgjmmtTu",
      rg: "ABCDefgjmmtTu",
      sed: "e",
      head: "cn",
      tail: "cn",
      cat: "",
      find: "",
    };

    const REASON =
      "[bash-guard] Blocked: bash reading/searching project files is not allowed (AGENTS.md). Search: grep or aft_search tool. File content: read (startLine/endLine) or aft_zoom. Structure: aft_outline. Edits: edit tool. Split the command: only the search/read stage (grep/egrep/fgrep/rg/find/cat/sed/head/tail) is banned — run the remaining stages separately.";

    function tokenize(command: string): string[][][] {
      const pipelines: string[][][] = [];
      let stage: string[] = [];
      let i = 0;
      const n = command.length;
      let word = "";
      let seen = false;
      let paren = 0;
      let backtick = false;
      const pushWord = () => {
        if (seen) {
          stage.push(word);
          word = "";
          seen = false;
        }
      };
      const flushStage = () => {
        pushWord();
        if (stage.length) pipelines[pipelines.length - 1]!.push(stage);
        stage = [];
      };
      const flushPipeline = () => {
        flushStage();
        pipelines.push([]);
      };
      flushPipeline();
      while (i < n) {
        const ch = command[i];
        const atTop = paren === 0 && !backtick;
        if (atTop && ch === "\\" && i + 1 < n) {
          word += command[i + 1];
          seen = true;
          i += 2;
          continue;
        }
        if (atTop && (ch === "'" || ch === '"')) {
          let j = i + 1;
          while (j < n && command[j] !== ch) j++;
          const end = Math.min(j, n);
          word += command.slice(i + 1, end);
          seen = true;
          i = Math.min(j + 1, n);
          continue;
        }
        if (atTop && ch === "|") {
          if (command[i + 1] === "|") {
            flushStage();
            flushPipeline();
            i += 2;
          } else {
            flushStage();
            i += 1;
          }
          continue;
        }
        if (atTop && (ch === "&" || ch === ";" || ch === "\n")) {
          const isRedirectAmp = ch === "&" && seen && word.endsWith(">");
          if (!isRedirectAmp) {
            if (ch === "&" && command[i + 1] === "&") i += 1;
            flushStage();
            flushPipeline();
            i += 1;
            continue;
          }
        }
        if (atTop && ch === "$" && command[i + 1] === "(") {
          word += "$(";
          seen = true;
          paren = 1;
          i += 2;
          continue;
        }
        if (backtick) {
          if (ch === "`") backtick = false;
          word += ch;
          seen = true;
          i += 1;
          continue;
        }
        if (paren > 0) {
          if (ch === "(") paren += 1;
          else if (ch === ")") {
            paren -= 1;
            if (paren === 0) {
              word += ")";
              i += 1;
              continue;
            }
          }
          word += ch;
          seen = true;
          i += 1;
          continue;
        }
        if (ch === "`") {
          backtick = true;
          word += ch;
          seen = true;
          i += 1;
          continue;
        }
        if (/\s/.test(ch)) {
          pushWord();
          i += 1;
          continue;
        }
        word += ch;
        seen = true;
        i += 1;
      }
      flushStage();
      return pipelines;
    }

    function stageArgs(tokens: string[]): string[] {
      const out: string[] = [];
      let skipNext = false;
      for (const t of tokens) {
        if (skipNext) {
          skipNext = false;
          continue;
        }
        if (/^<\(/.test(t)) continue;
        if (/^[0-9]*(>>|>|<)$/.test(t) || /^[0-9]*<</.test(t)) {
          skipNext = true;
          continue;
        }
        if (/^[0-9]*[<>]/.test(t)) continue;
        out.push(t);
      }
      return out;
    }

    export function bashGuardVerdict(command: string, root: string): string | null {
      const rootAbs = resolve(root);
      const inProject = (p: string): boolean => {
        if (p.includes("$") || p.includes("`")) return false;
        let q = p;
        if (q === "~" || q.startsWith("~/")) q = homedir() + q.slice(1);
        const glob = q.search(/[*?[]/);
        if (glob >= 0) q = q.slice(0, glob);
        const r = resolve(cwd, q);
        return r === rootAbs || r.startsWith(rootAbs + sep);
      };
      let cwd = rootAbs;
      for (const pipe of tokenize(command)) {
        for (let si = 0; si < pipe.length; si++) {
          const args = stageArgs(pipe[si]);
          let idx = 0;
          while (idx < args.length && /^[A-Za-z_][A-Za-z0-9_]*=/.test(args[idx])) idx++;
          if (idx >= args.length) continue;
          const name = args[idx].slice(args[idx].lastIndexOf("/") + 1);
          const rest = args.slice(idx + 1);
          if (name === "cd" || name === "pushd") {
            const t = rest[0];
            // ~/... раскрываем как в inProject: иначе guard-cwd root/~/... ложно считается «внутри проекта»
            // cd без операнда уходит в $HOME, как в shell: иначе последующие стадии guard читает из «внутри проекта»
            if (!t) cwd = homedir();
            else if (!t.includes("$") && !t.includes("`")) cwd = resolve(cwd, t === "~" || t.startsWith("~/") ? homedir() + t.slice(1) : t);
            continue;
          }
          if (!BANNED.has(name)) continue;
          const fromPipe = si > 0;
          const valueChars = VALUE_SHORT[name] ?? "";
          const operands: string[] = [];
          let hasVersion = false;
          let explicitPattern = false;
          let literal = false;
          for (let k = 0; k < rest.length; k++) {
            const t = rest[k];
            if (literal) {
              operands.push(t);
              continue;
            }
            if (t === "--") {
              literal = true;
              continue;
            }
            if (t.startsWith("-") && t !== "-" && !t.includes(" ") && !t.startsWith("---")) {
              if (/^(--version|--help)$/.test(t) || /^-(version|help|V)$/.test(t)) hasVersion = true;
              const chars = t.slice(1).replace(/=.+$/, "");
              if (t.startsWith("--") || /^\d+$/.test(chars)) continue;
              let consumesNext = false;
              for (const c of chars) if (valueChars.includes(c) && c === chars.at(-1)) consumesNext = true;
              if (chars === "e") explicitPattern = true;
              if (consumesNext) k++;
              continue;
            }
            operands.push(t);
          }
          if (hasVersion) continue;
          if (name === "find") {
            const start = operands[0] ?? ".";
            if (inProject(start)) return REASON;
            continue;
          }
          if (name === "sed") {
            const files = explicitPattern ? operands : operands.slice(1);
            if (files.some((f) => inProject(f))) return REASON;
            continue;
          }
          if (name === "cat" || name === "head" || name === "tail") {
            if (operands.some((f) => inProject(f))) return REASON;
            continue;
          }
          const paths = explicitPattern ? operands : operands.slice(1);
          if (paths.length === 0) {
            if (!fromPipe && inProject(cwd)) return REASON;
            continue;
          }
          if (paths.some((p) => inProject(p))) return REASON;
        }
      }
      return null;
    }

    export default function (pi: ExtensionAPI) {
      pi.on("tool_call", (event, ctx) => {
        if (event.toolName !== "bash") return;
        const command = (event.input as { command?: string }).command;
        if (!command) return;
        const reason = bashGuardVerdict(command, ctx.cwd);
        if (reason) return { block: true, reason };
      });
    }
  '';

  permissionSchemaCheckSource = /* typescript */ ''
    import { unifiedConfigSchema } from "./config-schema.ts";
    import { readFileSync } from "node:fs";

    const doc = JSON.parse(readFileSync(process.argv[2], "utf8"));
    const result = unifiedConfigSchema.safeParse(doc);
    if (!result.success) {
      for (const issue of result.error.issues) {
        console.error((issue.path.join("/") || "/") + ": " + issue.message);
      }
      process.exit(1);
    }
    console.log("pi-permission-config.json is valid against the extension's zod schema");
  '';

  # Шлюз режет ответ по своему потолку генерации, и pi считает оборванное саммари
  # фатальной ошибкой: "Compaction failed: Summarization failed: generation hit the
  # token cap and the summary is incomplete". Режет потому, что саммаризатор просит
  # бюджет размышлений по умолчанию (16384), и рассуждение съедает тот же лимит, что
  # и текст саммари. Повтор без размышлений в потолок укладывается целиком.
  piCompactionRetrySource = /* typescript */ ''
    import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

    const TOKEN_CAP = /hit the token cap/;

    export default function (pi: ExtensionAPI) {
      // Следующая попытка — без размышлений. Ставится только после провала именно
      // по потолку: первая попытка всегда идёт как есть.
      let retryWithoutThinking = false;
      let attemptIsRetry = false;
      type ThinkingLevel = ReturnType<typeof pi.getThinkingLevel>;
      let levelToRestore: ThinkingLevel | null = null;

      const restore = () => {
        if (levelToRestore === null) return;
        const level = levelToRestore;
        levelToRestore = null;
        pi.setThinkingLevel(level);
      };

      pi.on("session_before_compact", () => {
        attemptIsRetry = retryWithoutThinking;
        if (!attemptIsRetry) return;
        levelToRestore = pi.getThinkingLevel();
        pi.setThinkingLevel("off");
      });

      pi.on("session_compact", () => {
        retryWithoutThinking = false;
        attemptIsRetry = false;
        restore();
      });

      pi.on("session_compact_failed", (event, ctx) => {
        if (attemptIsRetry) {
          // вторая попытка тоже не прошла — дальше не дёргаем, остаётся исходная ошибка
          retryWithoutThinking = false;
          attemptIsRetry = false;
          restore();
          return;
        }
        if (event.aborted || !TOKEN_CAP.test(event.errorMessage ?? "")) return;
        retryWithoutThinking = true;
        ctx.ui.notify("Компакция упёрлась в потолок генерации — повторяю без размышлений", "warning");
        // Ручную компакцию повторяем сами, когда pi допишет провал. Автокомпакцию
        // запускать нельзя: ctx.compact() прерывает текущий ход агента, а автокомпакция
        // идёт внутри хода — pi сама повторит её на следующей проверке, и флаг уже
        // выставлен на попытку без размышлений.
        if (event.reason !== "manual") return;
        setTimeout(() => {
          try {
            ctx.compact({ onError: () => {} });
          } catch {
            retryWithoutThinking = false;
          }
        }, 0);
      });

      pi.on("session_shutdown", () => {
        restore();
      });
    }
  '';

in
{
  perSystem =
    {
      pkgs,
      llm-agents,
      ...
    }:
    {
      packages = {
        pi = llm-agents.pi;
        pi-acp = llm-agents.pi-acp;
      };
      checks.pi-extensions = pkgs.callPackage mkPiExtensions { };
      checks."bash-guard" =
        let
          guard = pkgs.writeText "bash-guard.ts" bashGuardSource;
          cases = [
            "grep -n 'phone/list' services/api/protos/uc/mkd_adapter.proto"
            "grep -rn 'GetSipDomain' services/api/protos/uc/*.proto"
            "cd /home/dias/Work/core && grep -n 'PpsPhoneList\\|PpsPhone\\|SipTrunk\\|SipDomain' services/api/protos/uc/mkd_adapter.proto"
            "grep -n 'GetUsersShortInfo\\|UserInfo\\|GeneralUserInfo' services/api/protos/uc/user.proto | head -40"
            "grep -n 'company_id\\|companyName\\|Company' services/api/protos/uc/*.proto | head -60"
            "grep -n 'companyId' services/agent/... | head -30"
            "cat /home/dias/Work/core/services/mkd-lk-api-gw/internal/middleware/trace.go"
            "sed -n '515,545p' /home/dias/Work/core/docker-compose.yml"
            "sed -n '495,520p' docker-compose.yml"
            "head -20 src/config/config.go && grep -n 'company\\|Company' src/s..."
            "cd /home/dias/Work/core/services/mkd-lk-api-gw && find . -type f \\( -name 'config*.go' -o -name 'config*.yml' \\)"
            "find . -type f -not -path './swagger-api*' -not -name 'swagger.json' | head -80"
            "head -40 docker-compose.yml"
            "tail -30 services/api/protos/uc/call.proto"
            "cat services/mkd-lk-api-gw/go.mod"
            "grep -rn 'externalUserId' services/ --include='*.go' | head -20"
            "grep 'pattern'"
            "rg -n 'phone' services/"
            "sed -i 's/old/new/g' services/x/main.go"
            "grep -E \"--- FAIL\" services/x_test.go"
            "grep -h '^app:' services/*/config/logs-collector.yml 2>/dev/null | sort | uniq -c"
            "git status --short --branch | head -5"
            "git status --short --branch | head -5; git -C /home/dias/Work/core branch --show-current"
            "git log --oneline -5"
            "go build ./..."
            "GO111MODULE=on go build -gcflags=all=\"-trimpath=$(go env GOMODCACHE)\" ./cmd"
            "ls docs/"
            "wc -l docs/agent-api.md"
            "make test"
            "go test ./internal/... 2>&1 | grep FAIL"
            "make build | tail -20"
            "cat /home/dias/go/pkg/mod/git.protei.ru/protei-golang/passlib/v3@v3.2.0/service/user_session_info.go"
            "grep -rn 'GetUserId' $(go env GOMODCACHE)/git.protei.ru/protei-golang/ 2>/dev/null | grep -v _test | head -15"
            "grep --version"
            "find / -name 'pi-agent' 2>/dev/null | head -5"
            "cd /home/dias/go/pkg/mod && grep -rn 'func GetLogin' . 2>/dev/null | head -5"
            "echo 'hello world' | head -1"
            "git grep -n 'companyId' services/ | head"
            "cat /etc/hostname"
            "ls -la && pwd"
            "sed -n '10,20p' /tmp/notes.txt"
            "tail -f /var/log/nginx/error.log | head"
            "git diff | head -40"
            "go vet ./... && go test -run TestCompany ./... | head"
            "head -5 /proc/cpuinfo"
            "grep -E \"^=== RUN|--- FAIL\" /tmp/alw_test2.log | grep -B1 -A1 \"FAIL\" | head; grep -E \"--- FAIL\" /tmp/alw_test2.log | head"
            # регрессия cd ~: guard-cwd после cd ~/... вне проекта, баны без operand'ов не срабатывают
            "cd ~/.pi/agent/sessions && tail -10 x.jsonl"
            "cd ~/tmp && grep pattern file.txt"
            # banned-стадия рядом с git блокирует весь вызов: git-часть надо запускать отдельно
            "git diff nixos/modules/features/pi.nix; find docs -type f"
            # cd без операнда в shell уходит в $HOME: чтение вне проекта разрешено, guard-cwd не залипает «внутри проекта»
            "cd && grep pattern file.txt"
          ];
          driver = pkgs.writeText "bash-guard-test.mjs" ''
            import { bashGuardVerdict } from "${guard}";
            const cases = ${builtins.toJSON cases};
            const root = "/home/dias/Work/core";
            const expect = [ "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "block", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "pass", "block", "pass" ];
            let failed = 0;
            for (let i = 0; i < cases.length; i++) {
              const blocked = bashGuardVerdict(cases[i], root) !== null;
              const want = expect[i] === "block";
              if (blocked !== want) {
                console.error("FAIL want=" + expect[i] + " got=" + (blocked ? "block" : "pass") + ": " + cases[i]);
                failed++;
              }
            }
            if (failed > 0) {
              console.error(failed + " of " + cases.length + " cases failed");
              process.exit(1);
            }
            console.log("bash-guard: all " + cases.length + " cases pass");
          '';
        in
        pkgs.runCommand "bash-guard-test" { nativeBuildInputs = [ pkgs.nodejs ]; } ''
          node ${driver}
          touch "$out"
        '';
      # Ретрай компакции — поведение, а не чистая функция: нужна настоящая pi против
      # бэкенда, который режет саммари. Тест поднимает pi в rpc-режиме и mock-шлюз с
      # потолком, записанным с agent.ai.protei.ru.
      checks."pi-compaction-retry" =
        let
          ext = pkgs.writeText "compaction-retry.ts" piCompactionRetrySource;
          test = ../../../tests/pi-compaction-retry.mjs;
        in
        pkgs.runCommand "pi-compaction-retry" { nativeBuildInputs = [ pkgs.nodejs ]; } ''
          HOME=$TMPDIR PI_BIN=${llm-agents.pi}/bin/pi EXTENSION=${ext} timeout 900 node ${test}
          touch "$out"
        '';
    };

  flake.nixosModules.pi =
    { config, pkgs, ... }:
    {
      config = {
        programs.nix-ld.enable = true;

        # the extension silently drops the whole config on schema failure, so a
        # syntactically valid but schema-invalid file is indistinguishable at
        # runtime from an absent one; the check runs the extension's own zod
        # schema against the rendered file
        system.build."pi-permission-schema-check" =
          let
            ext = pkgs.callPackage mkPiExtensions { };
            extNodeModules = "${ext}/node_modules";
            pkg = "${extNodeModules}/@gotgenes/pi-permission-system";
            cfg =
              config.home-manager.users.dias.home.file.".pi/agent/extensions/pi-permission-system/config.json".source;
            checkScript = pkgs.writeText "check-permission-schema.mts" permissionSchemaCheckSource;
          in
          pkgs.runCommand "pi-permission-config-schema"
            {
              nativeBuildInputs = [ pkgs.nodejs ];
            }
            ''
              # node не снимает типы для файлов под node_modules, поэтому
              # config-schema.ts копируется наружу вместе со ссылкой на zod расширения
              mkdir -p $out/validate/node_modules
              cp ${pkg}/src/config/config-schema.ts $out/validate/
              cp ${checkScript} $out/validate/check.mts
              ln -s ${extNodeModules}/zod $out/validate/node_modules/zod
              node $out/validate/check.mts ${lib.escapeShellArg cfg}
            '';
      };
    };

  flake.homeModules.pi =
    {
      config,
      osConfig,
      lib,
      pkgs,
      llm-agents,
      ...
    }:

    let
      inherit (lib)
        mkAfter
        ;

      piAgentDir = "${config.home.homeDirectory}/.pi/agent";

      piExtensions = pkgs.callPackage mkPiExtensions { };

      readSecret = name: "!cat ${config.sops.secrets.${name}.path}";

      modelsConfig =
        let
          proteiModel = id: name: {
            inherit id;
            inherit name;
            reasoning = true;
            input = [
              "text"
              "image"
            ];
            contextWindow = 262144;
            maxTokens = 32768;
            samplingParams = {
              temperature = 1.0;
              top_p = 0.95;
              top_k = 20;
              presence_penalty = 0.0;
              repetition_penalty = 1.0;
            };
            samplingParamsByThinkingLevel.off = {
              temperature = 0.7;
              top_p = 0.8;
              presence_penalty = 1.5;
            };
            thinkingLevelMap = {
              off = "none";
              minimal = null;
              low = "low";
              medium = "medium";
              high = "high";
              xhigh = null;
              max = null;
            };
            compat = {
              supportsDeveloperRole = false;
              thinkingFormat = "chat-template";
              # TODO: если LiteLLM/vLLM Протея отвечает 400 — первым убрать это поле
              thinkingTokenBudgetField = "thinking_token_budget";
              sendSessionAffinityHeaders = true;
              chatTemplateKwargs = {
                enable_thinking = {
                  "$var" = "thinking.enabled";
                };
                reasoning_effort = {
                  "$var" = "thinking.effort";
                  omitWhenOff = true;
                };
              };
            };
          };
          proteiProvider = models: {
            baseUrl = "https://agent.ai.protei.ru/api";
            api = "openai-completions";
            apiKey = readSecret "work_ai/litellm_api_key";
            inherit models;
          };
        in
        {
          providers.Protei = proteiProvider [
            (proteiModel "agent_proteya" "Protei Coding")
            (proteiModel "agent_proteya_slow" "Protei Small")
          ];
          providers.ProteiStrict = proteiProvider [
            (
              removeAttrs (proteiModel "agent_proteya" "Protei Strict") [ "samplingParamsByThinkingLevel" ]
              // {
                contextWindow = 262144;
                maxTokens = 32768;
                samplingParams = {
                  temperature = 0.7;
                  top_p = 0.8;
                  top_k = 20;
                  presence_penalty = 1.5;
                  repetition_penalty = 1.0;
                };
              }
            )
          ];
        };

      mcpConfig = {
        mcpServers = {
          youtrack = {
            description = "Protei YouTrack: search and read issues";
            url = "https://youtrackmcp-uat.ai.protei.ru/mcp";
            headers."youtrack-token" = readSecret "youtrack/token";
          };
          gitlab = {
            description = "Protei GitLab: projects, merge requests, pipelines";
            command = "uvx";
            args = [
              "--from"
              "git+ssh://git@${config.programs.harness.internalGitHost}/qa-stuff/llm/mcp/gitlab.git"
              "gitlab-mcp-server"
            ];
            env = {
              GITLAB_URL = "https://${config.programs.harness.internalGitHost}";
              GITLAB_TOKEN = readSecret "git/gitlab_mcp_token";
            };
            # Запись — только через glab в bash (свой токен, обычные правила bash):
            # сервер целиком `hidden`, а чтение открывается списком. Новая пишущая
            # ручка сервера так остаётся недоступной, а не открывается по умолчанию.
            exposure = "hidden";
            toolExposure = {
              "get_*" = "codemode";
              "list_*" = "codemode";
              "search_*" = "codemode";
              compare_branches = "codemode";
              download_job_artifacts = "codemode";
            };
          };
          rag = {
            description = "Protei knowledge base search (LightRAG)";
            command = "uvx";
            args = [
              "--from"
              "git+ssh://git@${config.programs.harness.internalGitHost}/qa-stuff/llm/mcp/lightrag-mcp.git"
              "lightrag-mcp"
            ];
            env = {
              LIGHTRAG_BASE_URL = readSecret "work_ai/lightrag_url";
              LIGHTRAG_TIMEOUT = "60";
              LIGHTRAG_VERIFY_SSL = "False";
            };
          };
          searxng = {
            description = "Web search and URL reading through local SearXNG";
            command = lib.getExe config.programs.harness.mcpSearxng;
            args = [ ];
            env.SEARXNG_URL = "http://127.0.0.1:${toString osConfig.services.searx.settings.server.port}";
          };
          postgres = {
            description = "Read-only queries to the local uc PostgreSQL database";
            command = "npx";
            args = [
              "-y"
              "@modelcontextprotocol/server-postgres@0.6.2"
              "postgresql://uc:ucPassword@localhost:5432/uc?sslmode=disable&options=-csearch_path%3Dcompany_0%2Cpublic"
            ];
          };
          gh_grep = {
            description = "Search code across public GitHub repositories";
            url = "https://mcp.grep.app";
          };
          context7 = {
            description = "Up-to-date documentation and code examples for libraries and frameworks";
            url = "https://mcp.context7.com/mcp";
          };
          protei-docs = {
            description = "Protei product documentation search: vcs, globus, ngn";
            url = "https://proteiknowledgemcp.ai.protei.ru";
            headers = {
              # список продуктов здесь, а не в промпте: поиск сужается до них (AI-A-20)
              "x-knowledge-areas" = "vcs,globus,ngn";
              "x-api-key" = readSecret "work_ai/litellm_api_key";
            };
          };
          codebase_memory = {
            description = "Code knowledge graph of indexed repositories";
            command = lib.getExe config.programs.harness.codebaseMemory;
            args = config.programs.harness.codebaseMemoryArgs;
            env = {
              CBM_ALLOWED_ROOT = config.home.homeDirectory;
            };
            toolExposure = {
              list_projects = "direct";
              index_repository = "direct";
              search_graph = "direct";
              trace_path = "direct";
              get_code_snippet = "direct";
              detect_changes = "direct";
              get_architecture = "direct";
            };
          };
          nixos = {
            description = "NixOS, Home Manager and nix-darwin packages, options and nixpkgs versions";
            command = lib.getExe config.programs.harness.mcpNixos;
            args = [ ];
          };
          chrome-devtools = {
            description = "Chrome DevTools for the running Chromium: pages, console, network, screenshots, performance";
            command = "npx";
            args = [
              "-y"
              "chrome-devtools-mcp@1.10.1"
              "--autoConnect"
              "--userDataDir"
              "${config.xdg.configHome}/chromium"
              "--no-usage-statistics"
              "--no-performance-crux"
            ];
            env.CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS = "1";
          };
          firefox-devtools = {
            description = "Firefox DevTools on the live Zen session (zen-beta-dev): tabs, console, network, screenshots, script";
            command = "npx";
            args = [
              "-y"
              "@mozilla/firefox-devtools-mcp@0.11.2"
              # Zen должен быть запущен через zen-beta-dev, иначе "No Marionette listener"
              "--connect-existing"
              # живой профиль отдаётся агенту целиком, поэтому модулей минимум
              "--tools"
              "pages"
              "network"
              "console"
              "screenshot"
              "script"
            ];
          };
          playwright = {
            description = "Playwright browser automation: accessibility snapshots, clicks, forms, screenshots";
            command = "npx";
            args = [
              "-y"
              "@playwright/mcp@0.0.86"
              # браузеры playwright не скачиваются: на NixOS их сборки не запускаются
              "--executable-path"
              "${pkgs.chromium}/bin/chromium"
              # профиль в памяти: не конфликтует с профилем chrome-devtools
              "--isolated"
              # снимки в кэш, а не в .playwright-mcp рабочего репозитория
              "--output-dir"
              "${config.xdg.cacheHome}/playwright-mcp"
            ];
            env.PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
          };
          uc-dev = {
            command = "${config.home.homeDirectory}/go/bin/uc-dev";
            args = [ "mcp" ];
            env.UC_DEV_CORE = "${config.home.homeDirectory}/Work/core";
          };
        };
      };

      settingsSeed = {
        defaultProvider = "Protei";
        defaultModel = "agent_proteya";
        # высокая ступень: без auto-роутера ничто не опускает её до medium
        defaultThinkingLevel = "high";
        defaultTools = [ "-powershell" ];
        thinkingBudgets = {
          low = 2048;
          medium = 4096;
          high = 6144;
        };
        compaction = {
          reserveTokens = 34000;
          keepRecentTokens = 20000;
        };
        packages = map (name: "${piExtensions}/node_modules/${name}") (lib.attrNames piExtensionDeps);
      };

      keybindingsOverrides = {
        # alt+t оставлен плагину pi-queue-steer-factory (смена lane); переключение
        # thinking level — на дефолте pi (shift+tab)
        "app.message.followUp" = "ctrl+enter";
      };

      aftConfig = {
        format_on_edit = true;
        # off блокирует каждую команду до завершения и не регистрирует
        # bash_status/bash_kill: залипшую команду нечем убить ни пользователю, ни агенту
        bash.background = true;
        # callgraph-индекс выключен, инструмент aft_callgraph и так в disabled_tools
        indexes.callgraph = false;
        lsp = {
          auto_install = false;
          # LSP всех языков из ownership-таблицы отдаёт нативный LSP агентов, не aft (ADR-0002)
          disabled = lib.attrNames config.programs.harness.lspOwnership;
        };
        disabled_tools = [
          "aft_inspect"
          "aft_safety"
          "aft_import"
          "aft_conflicts"
          "ast_grep_search"
          "ast_grep_replace"
          "aft_callgraph"
          "aft_delete"
          "aft_move"
        ];
        # семантика и реранкер в корпоративном embedder, ключ в PROTEI_AI_API_KEY
        semantic = {
          backend = "openai_compatible";
          model = "giga-embeddings-instruct";
          base_url = "https://embedder.ai.protei.ru/api/";
          api_key_env = "PROTEI_AI_API_KEY";
        };
        search.rerank = {
          backend = "remote";
          model = "bge-reranker-v2-m3";
          endpoint = "https://rerank.ai.protei.ru/api/";
          api_key_env = "PROTEI_AI_API_KEY";
          top_n = 20;
        };
      };

      toJsonFile = (pkgs.formats.json { }).generate;

      modelsJsonFile = toJsonFile "pi-models.json" modelsConfig;
      mcpJsonFile = toJsonFile "pi-mcp.json" mcpConfig;
      settingsSeedFile = toJsonFile "pi-settings-seed.json" settingsSeed;
      permissionConfig =
        let
          perms = config.programs.harness.permissions;
          rules =
            action: patterns: reason:
            lib.listToAttrs (
              map (p: {
                name = p;
                value = {
                  action = action;
                  reason = reason;
                };
              }) patterns
            );
          allows =
            patterns:
            lib.listToAttrs (
              map (p: {
                name = p;
                value = "allow";
              }) patterns
            );
          asks =
            patterns:
            lib.listToAttrs (
              map (p: {
                name = p;
                value = "ask";
              }) patterns
            );
        in
        {
          "$schema" =
            "https://raw.githubusercontent.com/gotgenes/pi-packages/main/packages/pi-permission-system/schemas/permissions.schema.json";
          yoloMode = true;
          permission = {
            "*" = "allow";
            external_directory_read = {
              "*" = "allow";
            };
            external_directory_write = {
              "*" = "ask";
              "~/Work/.herdr/worktrees/*" = "allow";
            };
            path = {
              "*" = "allow";
            }
            // rules "deny" perms.secretsPatterns perms.secretsReason
            // allows perms.secretsExceptions
            // {
              "/nix/store/*" = "allow";
            };
            path_write = {
              "*" = "allow";
            }
            // rules "deny" perms.protectedWritePatterns perms.protectedWriteReason
            // allows perms.protectedWriteExceptions
            // asks perms.metaFilePatterns;
            bash = {
              "*" = "ask";
            }
            // allows perms.bashAllowPatterns
            // asks perms.bashAskPatterns
            // lib.listToAttrs (
              map (d: {
                name = d.pattern;
                value = {
                  action = "deny";
                  reason = d.reason;
                };
              }) perms.bashDenyPatterns
            );
          };
          commandEffects = {
            git.subcommands = {
              log = "read";
              show = "read";
              status = "read";
              diff = "read";
              blame = "read";
              ls-files = "read";
              describe = "read";
              rev-parse = "read";
              # pathspec — read-ссылка на файлы, запись идёт в .git; сама команда под bash-правилами
              add = "read";
              commit = "read";
            };
            nix.effects = [ "read" ];
            jq.effects = [ "read" ];
            # wc/rg/cat/head/tail/grep уже в pure-reader core расширения; strings — вне, а write-опций нет
            strings.effects = [ "read" ];
          };
        };
      permissionConfigFile = toJsonFile "pi-permission-config.json" permissionConfig;
      keybindingsJsonFile = toJsonFile "pi-keybindings.json" keybindingsOverrides;
      aftJsonFile = toJsonFile "aft.jsonc" aftConfig;
      fffJsonFile = toJsonFile "pi-fff.json" {
        enabledFeatures = [ "autocomplete" ];
      };

      proteiAutoFile = pkgs.writeText "protei-auto.ts" /* typescript */ ''
        import type { Api, Model, ModelThinkingLevel } from "@earendil-works/pi-ai";
        import type { ExtensionAPI, ExtensionContext, ModelRouteRequest } from "@earendil-works/pi-coding-agent";
        import { calculateContextTokens, estimateTokens } from "@earendil-works/pi-coding-agent";
        import type { ReadonlyFooterDataProvider, Theme } from "@earendil-works/pi-coding-agent";
        import { truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";
        import { readFileSync, writeFileSync, mkdirSync, renameSync, unlinkSync } from "node:fs";
        import { homedir } from "node:os";
        import { dirname, join } from "node:path";

        const CFG = {
          alpha: 0.3,
          alphaDown: 0.6,
          fastGap: 3, // при таком разрыве small быстрее main — не ждём выдержки
          slowWallMs: 30_000,
          prefillTps: 1200,
          minTokens: 64,
          minSpanMs: 1000,
          stableSamples: 2,
          freshMs: 15 * 60_000,
          manualMs: 60 * 60_000,
          downBelow: [6, 25], // ступени авто-уровня; high (3) сюда не входит — он только вручную
          upAtLeast: [8, 30],
          slowBelow: 25, // main медленнее — читать некомфортно
          smallFactor: 1.5, // уход оправдан, только если small хотя бы в 1.5 раза быстрее
          backAtLeast: 30, // возврат в main выше зоны дискомфорта: 25–30 держим small
          dwellMs: 30 * 60_000,
          headroom: 16_384,
          brokenMs: 10 * 60_000,
        };
        const LEVELS = ["off", "low", "medium", "high"] as const;
        const FILE = join(homedir(), ".pi", "agent", "protei-auto.json");
        const VIRTUAL = { provider: "Protei", id: "auto" };
        const MAIN = "agent_proteya";
        const SMALL = "agent_proteya_slow";
        const TARGETS = {
          main: { provider: "Protei", id: MAIN },
          strict: { provider: "ProteiStrict", id: MAIN },
          small: { provider: "Protei", id: SMALL },
        };
        const BACKENDS = new Set(["Protei", "ProteiStrict"]);

        type Target = keyof typeof TARGETS;
        type RouterState = { pool: "main" | "small"; since: number; probe: boolean; auto?: number; manual?: { level: number; at: number } };
        type Shared = Record<string, { ewma: number; at: number }>;

        const capFor = (v: number) => CFG.downBelow.filter((t) => v >= t).length;
        const upFor = (v: number) => CFG.upAtLeast.filter((t) => v >= t).length;
        const levelIndex = (l: string) => LEVELS.indexOf(l as (typeof LEVELS)[number]);

        const readAll = (): Shared => {
          try {
            const j = JSON.parse(readFileSync(FILE, "utf8"));
            if (j && typeof j === "object" && !Array.isArray(j)) return j as Shared;
          } catch {}
          return {};
        };

        const ewmaOf = (id: string, now = Date.now()) => {
          const e = readAll()[id];
          return e && Number.isFinite(e.ewma) && Number.isFinite(e.at) && e.at <= now && now - e.at < CFG.freshMs ? e.ewma : undefined;
        };

        const writeEwma = (id: string, ewma: number) => {
          const tmp = `''${FILE}.''${process.pid}.''${Math.random().toString(36).slice(2)}.tmp`;
          try {
            mkdirSync(dirname(FILE), { recursive: true });
            writeFileSync(tmp, JSON.stringify({ ...readAll(), [id]: { ewma, at: Date.now() } }));
            renameSync(tmp, FILE);
          } catch {
            try {
              unlinkSync(tmp);
            } catch {}
          }
        };

        const contextTokens = (messages: ModelRouteRequest["messages"]) => {
          const i = messages.findLastIndex((m) => m.role === "assistant" && m.stopReason !== "error" && m.stopReason !== "aborted");
          const last = i >= 0 ? messages[i] : undefined;
          const base = last?.role === "assistant" ? calculateContextTokens(last.usage) : 0;
          return messages.slice(i + 1).reduce((sum, m) => sum + estimateTokens(m), base);
        };

        const E2E = (id: string) => `''${id}:e2e`;

        const isVirtual = (m: { provider: string; id: string } | undefined) => m?.provider === VIRTUAL.provider && m.id === VIRTUAL.id;

        export default function (pi: ExtensionAPI) {
          let pool: "main" | "small" = "main";
          let since = 0;
          let probe = false;
          let routed: Target = "main";
          let auto: number | undefined;
          let selected: string | undefined;
          let manual: { level: number; at: number } | undefined;
          let upTarget = -1;
          let upCount = 0;
          let first = 0;
          let last = 0;
          let chars = 0;
          let lastMain = Date.now();
          let broken: { id: string; at: number } | undefined; // бэкенд последнего провайдера-отказа, до CFG.brokenMs его обходим
          let usage: { ctx: number; hit: number } | undefined;
          let liveCtx: ExtensionContext | undefined;
          let rerender: (() => void) | undefined;
          let footerInstalled = false;
          let stored: string | undefined;
            const toolCounts = new Map<string, number>(); // намерено суммарные вызовы за сессию, reset не предусмотрен

          const backend = () => TARGETS[routed].id;

          const manualLeft = (now = Date.now()) => {
            if (manual && manual.level === 3) return Infinity; // high ручной и не истекает по manualMs — инвариант комментария в route
            if (manual && now - manual.at >= CFG.manualMs) {
              auto = manual.level;
              manual = undefined;
            }
            return manual ? Math.ceil((CFG.manualMs - (now - manual.at)) / 60_000) : 0;
          };

          const target = (v: number, cur: number) => {
            const cap = capFor(v);
            const up = upFor(v);
            return cap < cur ? cap : up > cur ? up : cur;
          };

          const level = (now = Date.now()) => (manual && manualLeft(now) ? manual.level : Math.min(auto ?? 1, 2)); // автоматика не поднимается выше medium

          const row = (width: number, left: string, center: string, right: string): string => {
            const lw = visibleWidth(left);
            const cw = visibleWidth(center);
            const rw = visibleWidth(right);
            const mid = width - lw - rw;
            if (mid < cw + 2) return truncateToWidth([left, center, right].filter(Boolean).join("  "), width, "");
            const before = Math.floor((mid - cw) / 2);
            return left + " ".repeat(Math.max(1, before)) + center + " ".repeat(Math.max(1, mid - cw - before)) + right;
          };

          const footerState = (ctx: ExtensionContext) => {
            const m = ctx.model;
            const virtual = isVirtual(m);
            let name: string, mmode: string, think: string, tmode = "";
            if (virtual) {
              name = TARGETS[routed].id;
              mmode = "auto";
              think = LEVELS[level()];
              const ml = manualLeft();
              tmode = ml === Infinity ? "man ∞" : ml ? "man " + ml + "m" : "auto";
            } else {
              name = (m && m.id) || "no-model";
              mmode = "manual";
              think = (ctx.thinkingLevel as string) || "off";
            }
            const cu = ctx.getContextUsage();
            const pct = cu ? cu.percent : null;
            return { name, mmode, think, tmode, pct, tps: ewmaOf(backend()) };
          };

          const statusText = (ctx: ExtensionContext): string => {
            const { name, mmode, think, tmode, pct, tps } = footerState(ctx);
            return [
              name + " ⟨" + mmode + "⟩",
              think + (tmode ? " ⟨" + tmode + "⟩" : ""),
              "ctx " + (pct === null || pct === undefined ? "?" : Math.round(pct) + "%"),
              tps === undefined ? "" : Math.round(tps) + " tok/s",
            ].filter(Boolean).join(" · ");
          };

          // word-wrap of ANSI-styled tokens into <=width rows; every token always stays visible
          const flow = (items: string[], width: number): string[] => {
            const rows: string[] = [];
            let cur = "";
            for (const it of items) {
              if (cur && visibleWidth(cur) + 1 + visibleWidth(it) > width) {
                rows.push(cur);
                cur = it;
              } else cur = cur ? cur + " " + it : it;
            }
            if (cur) rows.push(cur);
            return rows;
          };

          const padEnd = (s: string, w: number) => s + " ".repeat(Math.max(0, w - visibleWidth(s)));
          const padStart = (s: string, w: number) => " ".repeat(Math.max(0, w - visibleWidth(s))) + s;

          const buildFooter = (width: number, theme: Theme, fd: ReadonlyFooterDataProvider): string[] => {
            const ctx = liveCtx;
            if (!ctx) return [];
            const { name, mmode, think, tmode, pct, tps: v } = footerState(ctx);
            const dim = (s: string) => theme.fg("dim", s);
            let barText: string, barColor: "dim" | "warning" | "error";
            if (pct === null || pct === undefined) {
              barText = "░░░░░░░░░░ ?";
              barColor = "dim";
            } else {
              const filled = Math.max(0, Math.min(10, Math.round(pct / 10)));
              barText = "▓".repeat(filled) + "░".repeat(10 - filled) + " " + Math.round(pct) + "%";
              barColor = pct > 90 ? "error" : pct > 70 ? "warning" : "dim";
            }
            const st = fd.getExtensionStatuses();
            const lsp = st.get("lsp") || "";
            // V1 «приборка»: модель+ctx слева, LSP+tok/s справа; тулы мостятся
            // слева ниже, статусы остальных расширений закреплены в правом нижнем углу.
            // Правый столбец стрижётся последним, чипы тулов не скрываются никогда.
            const center = "";
            const railItems = Array.from(st.entries()).filter(([k]) => k !== "lsp" && !k.endsWith("protei-auto")).map(([, t]) => t).filter(Boolean);
            const chips = Array.from(toolCounts.entries()).sort(([a], [b]) => a.localeCompare(b)).map(([k, n]) => theme.fg("mdLink", k) + theme.fg("text", "×") + theme.fg("warning", n));
            const speed = v === undefined ? "" : "⚡ " + Math.round(v) + " tok/s";
            const l1c = "🪟 ctx " + theme.fg(barColor, barText);
            const l1l = "🤖 " + theme.fg("accent", name) + " " + dim("⟨" + mmode + "⟩") + " · " + theme.fg("success", think) + (tmode ? " " + dim("⟨" + tmode + "⟩") : "") + "  " + l1c;
            const speedText = speed ? theme.fg("warning", speed) : "";
            const full = [lsp ? "🧰 " + theme.fg("mdLink", lsp) : "", speedText].filter(Boolean).join("  ");
            const l1r = visibleWidth(l1l) + visibleWidth(full) + 2 <= width ? full : speedText;
            let rail: string[] = [];
            let railW = 0;
            if (railItems.length) {
              const cap = Math.max(20, Math.floor(width / 2));
              const one = railItems.join(dim(" │ "));
              rail = visibleWidth(one) <= cap ? [one] : flow(railItems, cap);
              railW = Math.min(cap, Math.max(...rail.map(visibleWidth))) + 2;
            }
            const toolRows = chips.length ? flow(["🔧", ...chips], Math.max(20, width - railW)) : [];
            const n = Math.max(toolRows.length, rail.length, 1);
            const body: string[] = [];
            for (let i = 0; i < n; i++) {
              const t = i < toolRows.length ? toolRows[i] : "";
              const r = rail.length && i >= n - rail.length ? rail[i - (n - rail.length)] : "";
              const line = railW ? padEnd(t, width - railW) + padStart(r, railW) : padEnd(t, width);
              if (visibleWidth(line) > width) {
                body.push(truncateToWidth(t, width, ""));
                body.push(padStart(truncateToWidth(r, width, ""), width));
              } else body.push(line);
            }
            const l1 = row(width, l1l, "", l1r);
            // центр не влез между крыльями 1-й строки -> отдельной строкой под ней
            if (!center) return [l1, ...body];
            const spare = width - visibleWidth(l1l) - visibleWidth(l1r);
            if (spare >= visibleWidth(center) + 4) {
              const before = Math.floor((spare - visibleWidth(center)) / 2);
              return [l1l + " ".repeat(before) + center + " ".repeat(spare - before - visibleWidth(center)) + l1r, ...body];
            }
            return [l1, row(width, center, "", ""), ...body];
          };

          const installFooter = (ctx: ExtensionContext) => {
            if (footerInstalled) return;
            ctx.ui.setFooter((tui, theme, fd) => {
              rerender = () => tui.requestRender();
              footerInstalled = true;
              return {
                render(width: number) {
                  return buildFooter(width, theme, fd);
                },
                invalidate() {},
                dispose() {
                  footerInstalled = false;
                  rerender = undefined;
                },
              };
            });
          };

          const show = (ctx: ExtensionContext) => {
            if (!ctx.hasUI) return;
            liveCtx = ctx;
            installFooter(ctx);
            ctx.ui.setStatus("protei-auto", statusText(ctx));
            rerender?.();
          };

          const reset = () => {
            pool = "main";
            since = 0;
            probe = false;
            routed = "main";
            auto = undefined;
            manual = undefined;
            upTarget = -1;
            upCount = 0;
            lastMain = Date.now();
            broken = undefined;
            usage = undefined;
            stored = undefined;
          };

          const snapshot = (): RouterState => ({ pool, since, probe, auto, manual });

          const hydrate = (s: RouterState | undefined) => {
            const key = JSON.stringify(s ?? null);
            if (key === stored) return;
            stored = key;
            if (!s || (s.pool !== "main" && s.pool !== "small")) return;
            ({ pool, since, probe, auto, manual } = s);
            upTarget = -1;
            upCount = 0;
          };

          const persist = (): RouterState | undefined => {
            const key = JSON.stringify(snapshot());
            if (key === stored) return undefined;
            stored = key;
            return snapshot();
          };

          const choosePool = (now: number) => {
            const main = ewmaOf(E2E(MAIN), now);
            const small = ewmaOf(E2E(SMALL), now);
            const dwelt = now - since >= CFG.dwellMs;
            if (probe) return;
            if (pool === "main") {
              const slow = main !== undefined && main < CFG.slowBelow && (small === undefined || small >= CFG.smallFactor * main);
              const silent = main === undefined && small !== undefined && small >= CFG.upAtLeast[0] && now - lastMain > CFG.freshMs;
              const urgent = main !== undefined && small !== undefined && (main < CFG.slowBelow / 2 || small >= CFG.fastGap * main);
              if ((dwelt || urgent) && (slow || silent)) {
                pool = "small";
                since = now;
              }
              return;
            }
            if (!dwelt) return;
            if (main !== undefined && main >= CFG.backAtLeast) {
              pool = "main";
              since = now;
            } else if (main === undefined) {
              pool = "main";
              since = now;
              probe = true;
            }
          };

          const retarget = (next: Target) => {
            const prev = TARGETS[routed].id;
            routed = next;
            if (TARGETS[next].id === prev || auto === undefined) return;
            const v = ewmaOf(TARGETS[next].id);
            if (v !== undefined) auto = target(v, auto);
            upTarget = -1;
            upCount = 0;
          };

          const poolSample = (id: string, speed: number) => {
            const base = ewmaOf(E2E(id));
            const a = base !== undefined && speed < base ? CFG.alphaDown : CFG.alpha;
            const ewma = base === undefined ? speed : a * speed + (1 - a) * base;
            writeEwma(E2E(id), ewma);
            if (id === MAIN) lastMain = Date.now();
            if (id === MAIN && probe) {
              probe = false;
              if (ewma < CFG.backAtLeast) {
                pool = "small";
                since = Date.now();
              }
            }
          };

          const sample = (id: string, speed: number) => {
            const base = ewmaOf(id);
            const ewma = base === undefined ? speed : CFG.alpha * speed + (1 - CFG.alpha) * base;
            writeEwma(id, ewma);
            if (id !== backend() || auto === undefined) return;
            if (manual && manualLeft()) {
              // manual high скорость не понижает: он не истекает и владеет уровнем, пока пользователь не сменит
              if (manual.level < 3 && capFor(ewma) <= manual.level - 2) {
                manual = undefined;
                auto = capFor(ewma);
              }
              upCount = 0;
              return;
            }
            const t = target(ewma, auto);
            if (t > auto) {
              upCount = t === upTarget ? upCount + 1 : 1;
              upTarget = t;
              if (upCount >= CFG.stableSamples) {
                auto = t;
                upCount = 0;
              }
            } else {
              upCount = 0;
              auto = t;
            }
          };

          pi.registerVirtualModel<RouterState>({
            provider: VIRTUAL.provider,
            id: VIRTUAL.id,
            name: "Protei auto",
            thinkingLevels: [...LEVELS],
            contextWindow: 262144,
            maxTokens: 32768,
            route(request, ctx) {
              const now = Date.now();
              const find = (t: Target) => {
                const m = ctx.modelRegistry.find(TARGETS[t].provider, TARGETS[t].id);
                if (!m) throw new Error(`Model ''${TARGETS[t].provider}/''${TARGETS[t].id} is not in the catalog`);
                return m;
              };
              const keyOf = (m: { provider: string; id: string }) =>
                (Object.keys(TARGETS) as Target[]).find((t) => TARGETS[t].provider === m.provider && TARGETS[t].id === m.id);
              if (request.reason === "direct") {
                const big = contextTokens(request.messages) > Math.min(find("main").contextWindow, find("small").contextWindow) - CFG.headroom;
                const key = request.previous && keyOf(request.previous.model);
                const next: Target = key ? (big && key !== "strict" ? "strict" : key) : big ? "strict" : pool;
                return { model: find(next), thinkingLevel: request.thinkingLevel };
              }
              hydrate(request.state);
              if (broken && now - broken.at >= CFG.brokenMs) broken = undefined;
              const sticky = request.reason === "retry" ? request.failed : request.reason === "user" ? undefined : request.previous;
              const stickyKey = sticky && keyOf(sticky.model);
              const stickyLevel = sticky?.thinkingLevel;
              const limit = Math.min(find("main").contextWindow, find("small").contextWindow) - CFG.headroom;
              const big = contextTokens(request.messages) > limit;
              if (sticky && stickyKey && stickyLevel && levelIndex(stickyLevel) >= 0 && !(broken && TARGETS[stickyKey].id === broken.id)) {
                const continuation = request.reason === "continuation";
                const forceStrict = continuation && stickyKey !== "strict" && big;
                retarget(forceStrict ? "strict" : stickyKey);
                show(ctx);
                return { model: find(routed), thinkingLevel: stickyLevel, state: persist() };
              }
              const picked = levelIndex(request.thinkingLevel);
              // high автоматика больше не выбирает: выбранный high — ручной, и он не истекает по manualMs
              if (picked >= 0 && (picked > 2 || request.thinkingLevel !== selected)) {
                manual = { level: picked, at: now };
                upCount = 0;
              }
              selected = request.thinkingLevel;
              if (auto === undefined) auto = Math.max(0, levelIndex(request.thinkingLevel));
              const strict = big;
              if (!strict) {
                choosePool(now);
                // битый бэкенд пула: инвертируем пул, иначе retry-цикл долбит его до cooldown
                if (broken && TARGETS[pool].id === broken.id) {
                  pool = pool === "main" ? "small" : "main";
                  since = now;
                  probe = false;
                }
              }
              retarget(strict ? "strict" : pool);
              const model: Model<Api> = find(routed);
              const thinkingLevel: ModelThinkingLevel = LEVELS[level(now)];
              show(ctx);
              return { model, thinkingLevel, state: persist() };
            },
          });

          pi.on("session_start", async (_e, ctx) => {
            reset();
            selected = isVirtual(ctx.model) ? pi.getThinkingLevel() : undefined;
            show(ctx);
          });

          pi.on("model_select", async (e, ctx) => {
            selected = isVirtual(e.model) ? pi.getThinkingLevel() : undefined;
            show(ctx);
          });

          pi.on("thinking_level_select", async (e, ctx) => {
            if (!isVirtual(ctx.model) || selected === undefined || e.level === selected) return;
            selected = e.level;
            const l = levelIndex(e.level);
            if (l >= 0) manual = { level: l, at: Date.now() };
            upCount = 0;
            show(ctx);
          });

          pi.on("message_start", async () => {
            first = 0;
            last = 0;
            chars = 0;
          });

          pi.on("message_update", async (e) => {
            const ev = e.assistantMessageEvent;
            if (ev.type !== "thinking_delta" && ev.type !== "text_delta" && ev.type !== "toolcall_delta") return;
            const now = Date.now();
            if (!first) first = now;
            last = now;
            chars += ev.delta.length;
          });

          pi.on("message_end", async (e, ctx) => {
            if (e.message.role !== "assistant") return;
            // провайдерный отказ без дельта-токенов до failed-строки не доходит (!first) — треким битый бэкенд сразу
            if (e.message.stopReason === "error" && !/terminated/i.test(e.message.errorMessage ?? "") && BACKENDS.has(e.message.provider)) broken = { id: e.message.model, at: Date.now() };
            else if (e.message.stopReason === "stop") broken = undefined;
            if (!first) return;
            const msg = e.message;
            const tokens = msg.usage?.output || chars / 4;
            const span = last - first;
            const wall = Date.now() - msg.timestamp;
            const seen = (msg.usage?.input ?? 0) + (msg.usage?.cacheRead ?? 0);
            if (seen > 0) usage = { ctx: seen, hit: (msg.usage?.cacheRead ?? 0) / seen };
            first = 0;
            const failed = msg.stopReason === "error" && !/terminated/i.test(msg.errorMessage ?? "");
            // проба main не залипает: короткий, прерванный или упавший ответ её тоже закрывает
            if (probe && msg.model === MAIN && (msg.stopReason === "aborted" || failed || tokens < CFG.minTokens)) {
              probe = false;
              pool = "small";
              since = Date.now();
            }
            if (!BACKENDS.has(msg.provider) || msg.stopReason === "aborted" || failed) return;
            const busy = Math.max(wall - ((msg.usage?.input ?? 0) / CFG.prefillTps) * 1000, wall * 0.2);
            if (wall > 0 && (tokens >= CFG.minTokens || wall >= CFG.slowWallMs)) poolSample(msg.model, tokens / (busy / 1000));
            if (msg.stopReason === "error") return show(ctx);
            if (tokens >= CFG.minTokens && span >= CFG.minSpanMs) sample(msg.model, tokens / (span / 1000));
            show(ctx);
          });

          pi.on("turn_end", async (_e, ctx) => show(ctx));

            pi.on("tool_execution_start", (e) => {
            toolCounts.set(e.toolName, (toolCounts.get(e.toolName) ?? 0) + 1);
            rerender?.();
          });
        }
      '';

      piStats = pkgs.writeShellScriptBin "pi-stats" ''
        exec ${pkgs.python3}/bin/python3 ${
          pkgs.writeText "pi-stats.py" /* python */ ''
            import json
            import statistics
            import sys
            import time
            from collections import defaultdict
            from datetime import datetime
            from pathlib import Path

            days = int(sys.argv[1]) if len(sys.argv) > 1 else 7
            since = time.time() - days * 86400
            root = Path.home() / ".pi/agent/sessions"
            last_cut = {}
            rows = defaultdict(lambda: {"req": 0, "speed": [], "inp": 0, "hit": 0, "ctx": [], "small": 0, "strict": 0, "cut": 0, "err": 0, "tools": 0, "terr": 0, "blocked": 0, "comp": 0, "mask": 0})


            def day(ts):
                return time.strftime("%m-%d", time.localtime(ts))


            for f in root.glob("*/*.jsonl"):
                if f.stat().st_mtime < since:
                    continue
                for line in f.open():
                    try:
                        e = json.loads(line)
                    except ValueError:
                        continue
                    ts = datetime.fromisoformat(e.get("timestamp", "1970-01-01T00:00:00+00:00").replace("Z", "+00:00")).timestamp()
                    if ts < since:
                        continue
                    r = rows[day(ts)]
                    if e.get("type") == "compaction":
                        r["comp"] += 1
                    if e.get("type") == "custom" and e.get("customType") == "context-keeper":
                        cutoff = (e.get("data") or {}).get("cutoff")
                        r["mask"] += cutoff is not None and cutoff != last_cut.get(f)
                        last_cut[f] = cutoff
                    m = e.get("message") or {}
                    if e.get("type") != "message":
                        continue
                    if m.get("role") == "toolResult":
                        r["tools"] += 1
                        r["terr"] += bool(m.get("isError"))
                        text = json.dumps(m.get("content"))
                        first = ((m.get("content") or [{}])[0] or {}).get("text", "") if isinstance(m.get("content"), list) else str(m.get("content"))
                        r["blocked"] += bool(m.get("isError")) and first.startswith(("Blocked: this", "Skipped: you already ran"))
                    if m.get("role") != "assistant" or "Protei" not in str(m.get("provider")):
                        continue
                    u = m.get("usage") or {}
                    seen = (u.get("input") or 0) + (u.get("cacheRead") or 0)
                    r["req"] += 1
                    r["inp"] += seen
                    r["hit"] += u.get("cacheRead") or 0
                    if seen:
                        r["ctx"].append(seen)
                    r["small"] += m.get("model") == "agent_proteya_slow"
                    r["strict"] += m.get("provider") == "ProteiStrict"
                    r["err"] += m.get("stopReason") == "error"
                    r["cut"] += "terminated" in str(m.get("errorMessage", ""))
                    wall = ts - (m.get("timestamp") or 0) / 1000
                    if 0 < wall < 3600 and (u.get("output") or 0) > 0:
                        r["speed"].append(u["output"] / wall)

            print(f"{'day':5} {'req':>5} {'e2e/s':>6} {'cache':>6} {'ctx p50':>8} {'small':>6} {'strict':>6} {'err':>4} {'cut':>4} {'tool err':>8} {'blocked':>7} {'comp':>5} {'mask':>5}")
            for d in sorted(rows):
                r = rows[d]
                if not r["req"]:
                    continue
                speed = statistics.median(r["speed"]) if r["speed"] else 0
                hit = r["hit"] / r["inp"] if r["inp"] else 0
                ctx = statistics.median(r["ctx"]) / 1000
                terr = r["terr"] / r["tools"] if r["tools"] else 0
                print(f"{d:5} {r['req']:5} {speed:6.1f} {hit:6.0%} {ctx:7.0f}k {r['small'] / r['req']:6.0%} {r['strict'] / r['req']:6.0%} {r['err']:4} {r['cut']:4} {terr:8.0%} {r['blocked']:7} {r['comp']:5} {r['mask']:5}")
          ''
        } "$@"
      '';

      piEval = pkgs.writeShellScriptBin "pi-eval" ''
        exec ${pkgs.python3}/bin/python3 ${
          pkgs.writeText "pi-eval.py" /* python */ ''
            import argparse
            import hashlib
            import json
            import os
            import shutil
            import statistics
            import subprocess
            import sys
            import tarfile
            import time
            import io
            from collections import defaultdict
            from pathlib import Path

            HOME = Path.home()
            TASKS = HOME / ".pi/eval/tasks.jsonl"
            RESULTS = HOME / ".pi/eval/results.jsonl"
            TREES = HOME / ".pi/worktrees"


            def git(repo, *args, check=True, env=None):
                r = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, env=env)
                if check and r.returncode:
                    raise RuntimeError(f"git {' '.join(args)}: {r.stderr.strip()}")
                return r.stdout


            def task_id(repo, commit):
                return hashlib.sha1(f"{repo}:{commit}".encode()).hexdigest()[:8]


            def load_tasks():
                if not TASKS.exists():
                    return []
                out = []
                for line in TASKS.open():
                    try:
                        out.append(json.loads(line))
                    except ValueError:
                        continue
                return out


            def mine(args):
                repo = Path(args.repo).expanduser().resolve()
                commits = git(repo, "log", "--no-merges", "--format=%H", "-n", str(args.scan)).split()
                found = []
                for c in commits:
                    stat = git(repo, "show", "--numstat", "--format=", c).splitlines()
                    files = []
                    lines = 0
                    for s in stat:
                        parts = s.split("\t")
                        if len(parts) != 3:
                            continue
                        add, rem, name = parts
                        if add == "-":
                            continue
                        lines += int(add) + int(rem)
                        files.append(name)
                    go = [f for f in files if f.endswith(".go")]
                    tests = [f for f in go if f.endswith("_test.go")]
                    if not tests or len(go) == len(tests) or lines >= 300:
                        continue
                    pkgs = sorted({"./" + str(Path(t).parent) if str(Path(t).parent) != "." else "." for t in tests})
                    subject = git(repo, "show", "-s", "--format=%s", c).strip()
                    found.append({"repo": str(repo), "commit": c, "subject": subject, "tests": tests, "pkgs": pkgs})
                    if len(found) >= args.n:
                        break
                for t in found:
                    print(json.dumps(t, ensure_ascii=False))
                if args.add:
                    have = {(t["repo"], t["commit"]) for t in load_tasks()}
                    TASKS.parent.mkdir(parents=True, exist_ok=True)
                    with TASKS.open("a") as f:
                        for t in found:
                            if (t["repo"], t["commit"]) not in have:
                                t["id"] = task_id(t["repo"], t["commit"])
                                f.write(json.dumps(t, ensure_ascii=False) + "\n")


            def extract(repo, rev, dest, paths=None):
                cmd = ["git", "-C", str(repo), "archive", "--format=tar", rev]
                if paths:
                    cmd += ["--", *paths]
                data = subprocess.run(cmd, capture_output=True, check=True).stdout
                with tarfile.open(fileobj=io.BytesIO(data)) as t:
                    t.extractall(dest, filter="data")


            def parse_events(out):
                tokens = 0
                calls = 0
                for line in out.splitlines():
                    try:
                        e = json.loads(line)
                    except ValueError:
                        continue
                    if e.get("type") == "tool_execution_start":
                        calls += 1
                    if e.get("type") == "message_end":
                        m = e.get("message") or {}
                        if m.get("role") == "assistant":
                            u = m.get("usage") or {}
                            tokens += u.get("totalTokens") or ((u.get("input") or 0) + (u.get("output") or 0) + (u.get("cacheRead") or 0))
                return tokens, calls


            def run_task(t, timeout, label):
                repo = Path(t["repo"])
                tid = t["id"]
                tree = TREES / f"eval-{tid}"
                if tree.exists():
                    shutil.rmtree(tree)
                tree.mkdir(parents=True)
                res = {"id": tid, "label": label, "repo": t["repo"], "commit": t["commit"], "ts": time.time()}
                try:
                    extract(repo, t["commit"] + "^", tree)
                    env = {**os.environ, "GIT_AUTHOR_NAME": "eval", "GIT_AUTHOR_EMAIL": "eval@localhost", "GIT_COMMITTER_NAME": "eval", "GIT_COMMITTER_EMAIL": "eval@localhost"}
                    git(tree, "init", "-q")
                    git(tree, "add", "-A")
                    git(tree, "-c", "commit.gpgsign=false", "commit", "-q", "-m", "baseline", env=env)
                    body = "В этом Go-репозитории есть баг. Найди его и исправь."
                    start = time.time()
                    timed_out = False
                    try:
                        p = subprocess.run(["pi", "-p", "--mode", "json", "--no-session", body], cwd=tree, capture_output=True, text=True, timeout=timeout)
                        out = p.stdout
                    except subprocess.TimeoutExpired as e:
                        timed_out = True
                        out = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
                    res["wall"] = round(time.time() - start, 1)
                    res["timeout"] = timed_out
                    res["tokens"], res["tool_calls"] = parse_events(out)
                    res["diff_lines"] = sum(
                        int(x) for l in git(tree, "diff", "--numstat", "HEAD").splitlines() for x in l.split("\t")[:2] if x.isdigit()
                    )
                    extract(repo, t["commit"], tree, t["tests"])
                    g = subprocess.run(["go", "test", "-count=1", *t["pkgs"]], cwd=tree, capture_output=True, text=True, timeout=1800)
                    res["pass"] = g.returncode == 0 and not timed_out
                    res["test_tail"] = (g.stdout + g.stderr)[-500:]
                except Exception as e:
                    res["pass"] = False
                    res["error"] = str(e)[:300]
                finally:
                    shutil.rmtree(tree, ignore_errors=True)
                return res


            def run(args):
                tasks = load_tasks()
                if args.only:
                    tasks = [t for t in tasks if t.get("id") == args.only]
                if not tasks:
                    sys.exit("no tasks: use `pi-eval mine <repo> --add` first")
                label = os.environ.get("PI_EVAL_LABEL") or default_label()
                RESULTS.parent.mkdir(parents=True, exist_ok=True)
                for t in tasks:
                    t.setdefault("id", task_id(t["repo"], t["commit"]))
                    r = run_task(t, args.timeout, label)
                    with RESULTS.open("a") as f:
                        f.write(json.dumps(r, ensure_ascii=False) + "\n")
                    print(f"{r['id']} {'PASS' if r['pass'] else 'FAIL'} {r.get('wall', 0)}s tokens={r.get('tokens', 0)} calls={r.get('tool_calls', 0)}", flush=True)


            def default_label():
                r = subprocess.run(["git", "-C", str(HOME / "dotfiles"), "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
                return r.stdout.strip() or "unknown"


            def report(args):
                if not RESULTS.exists():
                    sys.exit("no results")
                rows = defaultdict(list)
                for line in RESULTS.open():
                    try:
                        r = json.loads(line)
                    except ValueError:
                        continue
                    rows[r.get("label", "?")].append(r)
                print(f"{'label':14} {'runs':>4} {'pass':>6} {'time p50':>9} {'tokens p50':>11} {'calls p50':>9}")
                for label, rs in rows.items():
                    passed = sum(1 for r in rs if r.get("pass")) / len(rs)
                    med = lambda k: statistics.median([r.get(k) or 0 for r in rs])
                    print(f"{label[:14]:14} {len(rs):4} {passed:6.0%} {med('wall'):8.0f}s {med('tokens') / 1000:10.0f}k {med('tool_calls'):9.0f}")


            def main():
                ap = argparse.ArgumentParser(prog="pi-eval")
                sub = ap.add_subparsers(dest="cmd", required=True)
                m = sub.add_parser("mine")
                m.add_argument("repo")
                m.add_argument("-n", type=int, default=20)
                m.add_argument("--scan", type=int, default=500)
                m.add_argument("--add", action="store_true")
                m.set_defaults(fn=mine)
                r = sub.add_parser("run")
                r.add_argument("--only")
                r.add_argument("--timeout", type=int, default=3600)
                r.set_defaults(fn=run)
                p = sub.add_parser("report")
                p.set_defaults(fn=report)
                args = ap.parse_args()
                args.fn(args)


            main()
          ''
        } "$@"
      '';

      forkPaneFile = pkgs.writeText "fork-pane.ts" /* typescript */ ''
        import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

        // /fork-pane — форк текущей сессии в соседнюю панель: herdr TUI (HERDR_ENV) или
        // herdr-app+herdr-core (HC_TERMINAL_ID). Форк делает сам pi (--fork читает
        // текущий jsonl и пишет новый), расширению остаются путь сессии,
        // направление сплита и запуск pi в новой панели.
        const MIN_WIDTH_FOR_RIGHT = 120; // обе половины остаются читаемыми (не уже 60)

        const json = (out: string) => {
          try {
            return JSON.parse(out);
          } catch {
            return {};
          }
        };

        export default function (pi: ExtensionAPI) {
          const herdr = process.env.HERDR_BIN_PATH ?? "herdr";
          // herdr TUI объявляется через HERDR_ENV, терминал herdr-core — через HC_TERMINAL_ID.
          const core = !process.env.HERDR_ENV && !!process.env.HC_TERMINAL_ID;
          let busy = false;
          pi.on("agent_start", () => {
            busy = true;
          });
          pi.on("agent_settled", () => {
            busy = false;
          });
          const fail = (ctx: ExtensionContext, why: string, out: string) =>
            ctx.ui.notify("fork-pane: " + why + (out.trim() ? ": " + out.trim().slice(0, 200) : ""), "error");

          // agent start берёт только shell с пустой строкой, а свежий shell ещё может
          // выполнять свой старт — ждём, пока в фокусе останется только shell.
          const shellIsIdle = async (pane: string) => {
            const info = await pi.exec(herdr, ["pane", "process-info", "--pane", pane], { timeout: 5000 });
            const proc = json(info.stdout).result?.process_info;
            const fg: { pid?: number }[] = proc?.foreground_processes ?? [];
            return typeof proc?.shell_pid === "number" && fg.length > 0 && fg.every((p) => p?.pid === proc.shell_pid);
          };

          pi.registerCommand("fork-pane", {
            description: "Fork this session into a new Herdr pane [right|down] [task]",
            handler: async (args, ctx) => {
              if (!core && process.env.HERDR_ENV !== "1") return fail(ctx, "not running inside a Herdr pane", "");
              const session = ctx.sessionManager.getSessionFile();
              if (!session) return fail(ctx, "the session is not saved to disk, nothing to fork", "");
              const rest = args.trim();
              const head = rest.split(" ")[0].toLowerCase();
              const asked = head === "right" || head === "down" ? head : "";
              const task = asked === "" ? rest : rest.slice(asked.length).trim();

              // Форк берётся из завершённого состояния: середина хода — это висящий
              // toolCall, и форк начинал его доигрывать, отправляя клавиши сам себе.
              if (busy) ctx.ui.notify("fork-pane: waiting for the running turn to finish", "info");
              await ctx.waitForIdle();

              // Аргументы запуска общие: pi принимает задачу позиционным сообщением.
              const fork = ["--fork", session];
              if (task !== "") fork.push("--", task);

              if (core) {
                // HC_TERMINAL_ID — адрес терминала, свою панель ищем по нему в ls.
                // pane.split исполняет argv напрямую (шелла нет) и наследует папку панели;
                // api раскладки у приложения нет, ширину берём из колонок самого pi.
                const ls = await pi.exec("herdr-app", ["ls"], { timeout: 5000 });
                const panes: { terminal?: string; pane?: string }[] = (json(ls.stdout).spaces ?? [])
                  .flatMap((s: any) => s.tabs ?? [])
                  .flatMap((t: any) => t.terminals ?? []);
                const myPane = panes.find((p) => p.terminal === process.env.HC_TERMINAL_ID)?.pane;
                if (typeof myPane !== "string") return fail(ctx, "herdr-app does not show this terminal", ls.stderr + ls.stdout);
                const dir = asked === "" ? ((process.stdout.columns ?? 0) >= MIN_WIDTH_FOR_RIGHT ? "right" : "down") : asked;
                const appSplit = await pi.exec(
                  "herdr-app",
                  ["do", "pane.split", JSON.stringify({ direction: dir, pane: myPane, argv: ["pi", ...fork] })],
                  { timeout: 10000 },
                );
                const appPane = json(appSplit.stdout).pane;
                if (appSplit.code !== 0 || typeof appPane !== "string") {
                  return fail(ctx, "herdr-app did not create a pane", appSplit.stderr + appSplit.stdout);
                }
                return ctx.ui.notify("Forked " + session.split("/").pop() + " into " + appPane + " (" + dir + ")", "info");
              }

              let direction = asked === "" ? "down" : asked;
              const self = process.env.HERDR_PANE_ID;
              if (asked === "" && self) {
                const layout = await pi.exec(herdr, ["pane", "layout", "--pane", self], { timeout: 5000 });
                const panes: { pane_id?: string; rect?: { width?: number } }[] =
                  json(layout.stdout).result?.layout?.panes ?? [];
                const rect = panes.find((p) => p.pane_id === self)?.rect;
                if (rect) direction = (rect.width ?? 0) >= MIN_WIDTH_FOR_RIGHT ? "right" : "down";
              }

              const split = await pi.exec(
                herdr,
                ["pane", "split", "--current", "--direction", direction, "--cwd", ctx.cwd, "--no-focus"],
                { timeout: 10000 },
              );
              const pane = json(split.stdout).result?.pane?.pane_id;
              if (typeof pane !== "string") return fail(ctx, "herdr did not create a pane", split.stderr + split.stdout);

              // Задача уходит позиционным сообщением pi: форк начинает с дела,
              // а не с хвоста чужого хода. Аргументы идут без шелла, кавычки безопасны.
              const start = ["agent", "start", "fork-" + Math.random().toString(36).slice(2, 8), "--kind", "pi", "--pane", pane, "--", ...fork];
              for (let i = 0; i < 20 && !(await shellIsIdle(pane)); i++) await new Promise((r) => setTimeout(r, 300));
              const ran = await pi.exec(herdr, start, { timeout: 70000 });
              if (ran.code !== 0) {
                await pi.exec(herdr, ["pane", "close", pane], { timeout: 5000 });
                return fail(ctx, "herdr did not start pi in " + pane, ran.stderr + ran.stdout);
              }
              const forked = json(ran.stdout).result?.agent?.agent_session?.value;
              ctx.ui.notify(
                "Forked " + (typeof forked === "string" ? forked.split("/").pop() : "the session") + " into " + pane + " (" + direction + ")",
                "info",
              );
            },
          });
        }
      '';

      bashGuardFile = pkgs.writeText "bash-guard.ts" bashGuardSource;
      compactionRetryFile = pkgs.writeText "compaction-retry.ts" piCompactionRetrySource;
    in
    {
      config = {

        assertions = [
          {
            assertion = piExtensionDeps."@cortexkit/aft-pi" == config.programs.harness.aftVersion;
            message = "piExtensionDeps in pi.nix pins @cortexkit/aft-pi to a version other than programs.harness.aftVersion";
          }
        ];

        programs.harness.configFiles = {
          pi-settings = settingsSeedFile;
          pi-models = modelsJsonFile;
          pi-mcp = mcpJsonFile;
          pi-keybindings = keybindingsJsonFile;
          pi-permissions = permissionConfigFile;
          pi-fff = fffJsonFile;
          aft = aftJsonFile;
        };

        home.packages = [
          llm-agents.pi
          piStats
          piEval
          llm-agents.pi-acp
          pkgs.gopls
          pkgs.nixd
          pkgs.pyright
          pkgs.rust-analyzer
          pkgs.typescript-language-server
          # @mozilla/firefox-devtools-mcp ищет geckodriver в PATH, иначе качает его в рантайме
          pkgs.geckodriver
        ];

        # Не ходить на pi.dev при старте: version check, remote model catalog, install telemetry
        home.sessionVariables = {
          PI_OFFLINE = "1";
          LLAMA_BASE_URL = config.programs.harness.localModelUrl;
          # каждый gopls поднимает дочерний telemetry-процесс, отключаем
          GOTELEMETRY = "off";
        };

        home.file.".pi/agent/agents/worker.md".text = ''
          ---
          name: worker
          description: general-purpose subagent for a focused task
          tools: read, grep, find, ls, bash, edit, write, aft_search, aft_outline, aft_zoom, lsp_diagnostics
          advertise: true
          systemPromptMode: append
          ---
          You are worker, a general-purpose subagent started by another agent. The first user message is your task and the only context you get.

          Do the task. If it changes files, run the narrowest check that proves the change (build, test or lint) before finishing. Never ask the user questions: if the task is ambiguous, pick the smallest reasonable interpretation and state it in your answer.

          Your final message is the only thing the caller sees. At most 40 lines: the result first, then one line per change or finding with its path:line, and how it was verified. Do not paste file contents or tool output.
        '';

        home.file.".pi/agent/agents/commit-time-estimator.md".text = ''
          ---
          name: commit-time-estimator
          description: оценивает время, потраченное на каждый git-коммит, по фактическим диффам (учёт рабочего времени)
          tools: read, grep, bash
          advertise: true
          systemPromptMode: append
          ---
          Ты commit-time-estimator, senior-разработчик, оценивающий, сколько времени ушло на каждый git-коммит. Запускается скиллом weekly-time: первое сообщение пользователя — список коммитов недели (репо, hash, тикет, дата, сообщение коммита).

          Метод:
          1. По каждому репо читай реальные диффы: `git -C <путь к репо> show --stat <hash>` и `git -C <путь к репо> show <hash>`. Сообщение коммита — только подсказка, оцениваешь содержание изменений.
          2. Оценивай по содержимому, не по размеру диффа:
             - механические изменения (переименование, бамп версии, reformat, codegen, копирование конфига, перенос файлов): 10–30m;
             - маленький дифф не значит маленькую задачу: однострочный фикс после долгих поисков, concurrency, security, panic или редкий баг — 1h–4h; если самого поиска в диффе не видно, ставь confidence low;
             - фича с тестами и доками: 1h–3h на коммит;
             - большой механический рефакторинг по многим файлам: 30m–1h;
             - сложная фича по нескольким файлам без тестов: 2h–4h.
          3. Мерж-коммиты («Merge branch X into develop») без конфликтов — не работа: не оценивай и в ответ не включай.
          4. Оценивай каждый коммит независимо и честно. Сумма оценок недели не должна сильно превышать 40h: если превышает, пересмотри завышенные.
          5. confidence high, если содержания диффа достаточно для оценки; low, если задача явно больше, чем видно в диффе (поиски, дебаг, дизайн), или коммит выглядит как хвост длинной работы.

          Ответ — строго JSON-массив без другого текста и без markdown-ограждений, один объект на коммит:
          [{"repo": "core", "hash": "abc1234", "ticket": "UC-12040", "minutes": 90, "confidence": "high", "note": "фича с тестами"}]
          note — не более 5 слов: что это за работа по сути.
        '';

        home.file.".pi/agent/models.json".source = modelsJsonFile;
        home.file.".pi/agent/keybindings.json".source = keybindingsJsonFile;
        home.file.".pi/agent/mcp.json".source = mcpJsonFile;
        home.file.".pi/agent/extensions/protei-auto.ts".source = proteiAutoFile;
        home.file.".pi/agent/extensions/fork-pane.ts".source = forkPaneFile;
        home.file.".pi/agent/extensions/bash-guard.ts".source = bashGuardFile;
        home.file.".pi/agent/extensions/compaction-retry.ts".source = compactionRetryFile;
        home.file.".pi/agent/extensions/pi-fff.json".source = fffJsonFile;
        home.file.".pi/agent/extensions/pi-permission-system/config.json".source = permissionConfigFile;

        xdg.configFile."cortexkit/aft.jsonc".source = aftJsonFile;
        xdg.configFile."ponytail/config.json".source = toJsonFile "ponytail-config.json" {
          defaultMode = "ultra";
        };

        home.activation.setupPi = mkAfter /* bash */ ''
          set -euo pipefail

          settings="${piAgentDir}/settings.json"

          mkdir -p "${piAgentDir}"
          if [[ -f "$settings" ]]; then
            # jq — внешний бинарник: при битом settings.json WARNING и продолжать, set -e валит весь switch
            if "${lib.getExe pkgs.jq}" --slurpfile seed "${settingsSeedFile}" '. * $seed[0]' "$settings" > "$settings.tmp"; then
              mv "$settings.tmp" "$settings"
            else
              rm -f "$settings.tmp"
              echo "WARNING: setupPi: jq merge into $settings failed, settings.json left unchanged" >&2
            fi
          else
            install -m644 "${settingsSeedFile}" "$settings"
          fi
        '';

        # Ротация нужна логам, но не сессиям: лог permission-system доходил до 10 МБ.
        home.activation.piRotate = mkAfter /* bash */ ''
          set -uo pipefail
          log() { printf '[pi] %s\n' "$*" >&2; }
          export PATH="${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.git
            ]
          }:$PATH"

          rotate() {
            local file="$1" keep="$2" limit="$3" size
            [[ -f $file ]] || return 0
            size=$(stat -c %s "$file" 2>/dev/null) || return 0
            (( size > limit )) || return 0
            if tail -n "$keep" "$file" > "$file.tmp"; then
              mv "$file.tmp" "$file"
              log "rotated $file ($size -> $(stat -c %s "$file") bytes)"
            else
              rm -f "$file.tmp"
              log "WARNING: could not rotate $file"
            fi
          }

          rotate "$HOME/.pi/agent/mcp.log" 200 1048576
          rotate "$HOME/.pi/agent/extensions/pi-permission-system/logs/pi-permission-system-permission-review.jsonl" 2000 2097152

        '';
      };
    };
}
