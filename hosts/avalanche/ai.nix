# Local AI, all on the laptop (nothing leaves the machine):
# - Ollama runs the models (API on 127.0.0.1:41434).
# - Open WebUI is the chat front end with file uploads, in the browser at
#   http://localhost:41080.
# - Alpaca is a desktop chat app for the same models, being tried as a
#   replacement for Open WebUI (which nixpkgs can't cache, so it builds from
#   source on every update). On first start, set its Ollama instance to
#   http://127.0.0.1:41434 in its preferences. Styled by desktop/gtk4.css.
# - aichat (home.nix) is the terminal side: questions, and turning a
#   description into a shell command (`aicmd`).
# Both services listen on the laptop only, on non-default ports so they don't
# collide with other services (Ollama's 11434 and 8080 are common defaults).
{ pkgs, ... }:

let
  ollamaPort = 41434;
  webuiPort = 41080;
in
{
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = ollamaPort;
    # Vulkan backend: runs models on the Iris Xe GPU (shared memory), easing
    # the CPU. If it misbehaves, switch to pkgs.ollama-cpu.
    package = pkgs.ollama-vulkan;
    # Downloaded in the background after the first switch (a few GB), then
    # kept in /var/lib/ollama. qwen3:4b for questions, qwen2.5-coder:3b for
    # quick shell commands. Others: `ollama pull <name>` (ollama.com/library).
    loadModels = [
      "qwen3:4b"
      "qwen2.5-coder:3b"
    ];
  };

  services.open-webui = {
    enable = true;
    host = "127.0.0.1"; # only reachable from the laptop itself
    port = webuiPort;
    environment = {
      OLLAMA_BASE_URL = "http://127.0.0.1:${toString ollamaPort}";
      # Single user on a local-only port: no login page.
      WEBUI_AUTH = "False";
      # No telemetry (the module's defaults, repeated since this replaces them).
      SCARF_NO_ANALYTICS = "True";
      DO_NOT_TRACK = "True";
      ANONYMIZED_TELEMETRY = "False";
    };
  };

  environment.systemPackages = [ pkgs.alpaca ];

  # So the `ollama` command (list, pull, ps) finds the service on its port.
  environment.variables.OLLAMA_HOST = "127.0.0.1:${toString ollamaPort}";
}
