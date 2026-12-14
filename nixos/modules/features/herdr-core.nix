{ ... }:
let
  coreSettings = {
    shell = [ "zsh" ];
    restore_screen = true;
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
        packages.herdr-core = llm-agents.herdr-core;
        checks.herdr-core-config =
          pkgs.runCommand "herdr-core-config" { nativeBuildInputs = [ pkgs.python3 ]; }
            ''
              python3 -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' ${
                (pkgs.formats.toml { }).generate "herdr-core-config.toml" coreSettings
              }
              touch "$out"
            '';
      };

  flake.homeModules.herdrCore =
    {
      lib,
      pkgs,
      llm-agents,
      ...
    }:
    let
      core = llm-agents.herdr-core;
      toml = pkgs.formats.toml { };
    in
    {
      home.packages = [ core ];

      xdg.configFile."herdr-core/config.toml".source =
        toml.generate "herdr-core-config.toml" coreSettings;

      # Every agent on the machine should know `hc` exists and what it is for.
      home.file.".claude/skills/herdr-core/SKILL.md".source =
        "${core}/share/skills/herdr-core/herdr-core/SKILL.md";
      home.file.".codex/skills/herdr-core/SKILL.md".source =
        "${core}/share/skills/herdr-core/herdr-core/SKILL.md";
      home.file.".pi/agent/skills/herdr-core/SKILL.md".source =
        "${core}/share/skills/herdr-core/herdr-core/SKILL.md";
      xdg.configFile."opencode/skills/herdr-core/SKILL.md".source =
        "${core}/share/skills/herdr-core/herdr-core/SKILL.md";
    };
}
