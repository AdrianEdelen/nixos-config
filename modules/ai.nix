# Local AI: Ollama on localhost, plus Alpaca and aichat as clients.
#
# A host that imports this must set:
#   custom.localAi.backend  which hardware runs the models
#   custom.localAi.models   which models to download
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.localAi;

  packages = {
    cpu = pkgs.ollama-cpu;
    vulkan = pkgs.ollama-vulkan; # any GPU with Vulkan, e.g. Intel Iris Xe
    cuda = pkgs.ollama-cuda; # NVIDIA
    rocm = pkgs.ollama-rocm; # AMD
  };
in
{
  options.custom.localAi = {
    backend = lib.mkOption {
      type = lib.types.enum (builtins.attrNames packages);
      description = "Hardware Ollama runs models on.";
    };

    models = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      description = "Ollama models to download (ollama.com/library). They are several GB each.";
    };

    defaultModel = lib.mkOption {
      type = lib.types.str;
      default = builtins.head cfg.models;
      description = "Model for `ai`. Defaults to the first of `models`.";
    };

    shellModel = lib.mkOption {
      type = lib.types.str;
      default = cfg.defaultModel;
      description = "Model `aicmd` uses to turn a description into a shell command.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 41434; # not Ollama's 11434, to stay clear of other services
    };
  };

  config = {
    assertions = [
      {
        assertion = cfg.backend != "cuda" || lib.elem "nvidia" config.services.xserver.videoDrivers;
        message = "custom.localAi.backend = \"cuda\" needs the NVIDIA driver (services.xserver.videoDrivers = [ \"nvidia\" ]).";
      }
      {
        assertion = lib.all (m: lib.elem m cfg.models) [
          cfg.defaultModel
          cfg.shellModel
        ];
        message = "custom.localAi.defaultModel and custom.localAi.shellModel must be in custom.localAi.models.";
      }
    ];

    services.ollama = {
      enable = true;
      host = "127.0.0.1";
      inherit (cfg) port;
      package = packages.${cfg.backend};
      loadModels = cfg.models;
    };

    virtualisation.vmVariant.services.ollama.loadModels = lib.mkForce [ ];

    environment.variables.OLLAMA_HOST = "127.0.0.1:${toString cfg.port}";
    environment.systemPackages = [ pkgs.alpaca ];

    # Clients for every home-manager user on this host.
    home-manager.sharedModules = [
      {
        programs.aichat = {
          enable = true;
          settings = {
            model = "ollama:${cfg.defaultModel}";
            clients = [
              {
                type = "openai-compatible";
                name = "ollama";
                api_base = "http://127.0.0.1:${toString cfg.port}/v1";
                models = map (name: { inherit name; }) cfg.models;
              }
            ];
          };
        };
        programs.fish.shellAbbrs = {
          ai = "aichat";
          aicmd = "aichat -m ollama:${cfg.shellModel} -e";
        };
      }
    ];
  };
}
