{ ... }:
let
  model = "mlabonne/gemma-3-4b-it-abliterated";
  port = 8085;
in
{
  flake.nixosModules.llamaCpp =
    { pkgs-unstable, ... }:
    {
      config = {
        services.llama-cpp = {
          enable = true;
          host = "127.0.0.1";
          inherit port;
          package = pkgs-unstable.llama-cpp.override {
            vulkanSupport = true;
          };
          modelsPreset = {
            "*".dedup-cache-models = "true";
            ${model} = {
              hf-repo = "bartowski/mlabonne_gemma-3-4b-it-abliterated-GGUF";
              hf-file = "mlabonne_gemma-3-4b-it-abliterated-Q4_K_M.gguf";
              load-on-startup = "false";
              ctx-size = "8192";
              cache-type-k = "q8_0";
              cache-type-v = "q8_0";
              temp = "1.0";
              top-p = "0.95";
              top-k = "64";
              jinja = "on";
              flash-attn = "on";
            };
          };
          extraFlags = [
            "--gpu-layers"
            "all"
            "--threads"
            "8"
            "--threads-batch"
            "20"
            "--parallel"
            "1"
            "--cache-ram"
            "2048"
            "--models-max"
            "1"
          ];
        };

        systemd.services.llama-cpp.serviceConfig = {
          CPUWeight = 20;
          IOWeight = 20;
          Nice = 10;
          MemoryHigh = "10G";
          OOMScoreAdjust = 500;
        };

      };
    };

  flake.homeModules.llamaCpp =
    { pkgs-unstable, ... }:
    {
      home.packages = [
        (pkgs-unstable.llama-cpp.override {
          vulkanSupport = true;
        })
      ];
    };
}
