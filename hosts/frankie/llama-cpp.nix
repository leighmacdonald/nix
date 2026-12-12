{
  pkgs,
  pkgsUnstable,
  lib,
  username,
  ...
}:
let
  models_dir = "/projects/models";
  # qwen4 support (upstream 74e7f446, "model: qwen4", #33626) is part of the
  # llama.cpp 1.1.1 that nixpkgs-unstable pins, so no patch is needed.
  llamaCpp =
    pkgsUnstable.llama-cpp.override {
      cudaSupport = true;
      rocmSupport = false;
      metalSupport = false;
      # Enable BLAS for optimized CPU layer performance (OpenBLAS)
      # blasSupport = true;
    };
  binary = "${llamaCpp}/bin/llama-server";
in
{
  hardware.nvidia-container-toolkit.enable = lib.mkForce true;
  environment = {
    # etc."llm/vllm.Dockerfile" = {
    #   text = ''
    #     FROM vllm/vllm-openai:latest-cu129
    #     RUN sudo apt-get update && sudo apt-get install -y --no-install-recommends git
    #     RUN uv pip install --system causal-conv1d mamba-ssm --no-build-isolation
    #     RUN uv pip install --system vllm[audio]==0.23.0
    #     # RUN uv pip install --system git+https://github.com/huggingface/transformers.git
    #   '';
    # };
    systemPackages = [
      pkgs.python314Packages.huggingface-hub
      pkgs.python314Packages.hf-transfer
      pkgsUnstable.llama-swap
      llamaCpp
    ];
  };
  users.groups.llama-swap = { };
  users.users.llama-swap = {
    isSystemUser = true;
    group = "llama-swap";
    extraGroups = [ "docker" ];
  };
  # system.activationScripts.buildVllm = ''
  #   ${pkgs.docker}/bin/docker build -t vllm-local -f "$(realpath /etc/llm/vllm.Dockerfile)" .
  # '';
  system.activationScripts.downloadModels = ''
    mkdir -p /projects/models
    chown -R ${username}:lusers /projects/models
    # Firefox/HF downloads can leave files mode 600; llama-swap runs as its
    # own user and must be able to read the models.
    chmod -R a+rX /projects/models
    # Add commands or derivations to populate your models here
  '';
  systemd.services.llama-swap.serviceConfig = {
    EnvironmentFile = "/etc/llama-swap/envfile";
  };
  services.llama-swap = {
    # Port 8080 is served by rtk-proxy (see ./rtk.nix); llama-swap only needs
    # to be reachable locally from there.
    port = 8080;
    listenAddress = "127.0.0.1";
    enable = true;
    package = pkgsUnstable.llama-swap;
    openFirewall = false;
    # Build-time validation stays disabled; model cmds rely on llama-swap's
    # own ${binary}/${models_dir}/${PORT} macros, resolved at startup.
    validateConfigFile = false;
    settings = {
      globalTTL = 1800;
      # apiKeys = [
      #   "\${env.API_KEY_1}"
      #   "\${env.API_KEY_2}"
      # ];
      macros = {
        inherit models_dir;
        inherit binary;
        docker_bin = "${pkgs.docker}/bin/docker";
        common_args = "--fit on -fitt 1024 --no-webui";
      };
      # No apiKeys: llama-swap serves unauthenticated requests. The envfile
      # secret is still consumed by opencode's web UI (see ./opencode.nix).
      models = {
        #               --spec-type draft-mtp \
        #--spec-draft-n-max 7 \
        #--spec-draft-p-min 0.75 \
        # default, (off), low, medium, high or max
        # Qwen3.8-27B (qwen35): hybrid SSM + full attention (interval 4), so
        # only ~16/65 layers carry KV cache (~18 KB/token with q4_0). Native
        # ctx is 262144 and all three quants ship a built-in MTP head
        # (nextn_predict_layers=1), hence draft-mtp everywhere. 256K ctx costs
        # ~5 GB KV: fits the 24 GB RTX 4090 at -ngl 65 with ~2 GiB headroom
        # on the 17 GB UD-Q4_K_XL; that entry runs -ngl 62 for extra margin.
        "Qwen3.8-27B-UD-Q4_K_XL" = {
          name = "Qwen3.8-27B-UD-Q4_K_XL";
          cmd = "\${binary} \
              -m \${models_dir}/Qwen3.8-27B-UD-Q4_K_XL.gguf \
              --mmproj \${models_dir}/mmproj-F16.gguf \
              -ngl 62  \
              --spec-type draft-mtp \
              --spec-draft-n-max 5 \
              --spec-draft-p-min 0.75 \
              --ctx-size 262144 \
              --no-mmproj-offload \
              --kv-unified \
              -fa on --jinja \
              --cache-ram -1 \
              --cache-type-k q4_0 \
              --cache-type-v q4_0 \
              --temp 1.0 \
              --min-p 0.0 \
              --top-k 20 \
              --top-p 0.95 \
              --presence-penalty 0.0 \
              --repeat-penalty 1.0 \
              --reasoning on \
              --reasoning-preserve \
              --chat-template-kwargs '{\"reasoning-effort\": \"xhigh\"}' \
              --port \${PORT}";
        };

        "Qwen3.8-27B-Uncensored" = {
          name = "Qwen3.8-27B-Uncensored";
          cmd = "\${binary} \
              -m \${models_dir}/Qwen3.8-27B-Uncensored-HauhauCS-Aggressive-IQ4_XS.gguf \
              --mmproj \${models_dir}/mmproj-F16.gguf \
              --spec-type draft-mtp \
              --spec-draft-n-max 5 \
              --spec-draft-p-min 0.75 \
              --ctx-size 262144 \
              --no-mmproj-offload \
              --kv-unified \
              -fa on --jinja \
              --cache-ram -1 \
              --cache-type-k q4_0 \
              --cache-type-v q4_0 \
              --temp 1.0 \
              --min-p 0.0 \
              --top-k 20 \
              --top-p 0.95 \
              --presence-penalty 0.0 \
              --repeat-penalty 1.0 \
              --reasoning on \
              --reasoning-preserve \
              --chat-template-kwargs '{\"reasoning-effort\": \"xhigh\"}' \
              --port \${PORT}";
        };

        "Qwen3.8-27B-UD-Q4_K_M" = {
          name = "Qwen3.8-27B-UD-Q4_K_M";
          cmd = "\${binary} \
              -m \${models_dir}/Qwen3.8-27B-UD-Q4_K_M.gguf \
              --mmproj \${models_dir}/mmproj-F16.gguf \
              -ngl 65  \
              --spec-type draft-mtp \
              --spec-draft-n-max 7 \
              --spec-draft-p-min 0.75 \
              --ctx-size 262144 \
              --no-mmproj-offload \
              --kv-unified \
              -fa on --jinja \
              --cache-ram -1 \
              --cache-type-k q4_0 \
              --cache-type-v q4_0 \
              --temp 1.0 \
              --min-p 0.0 \
              --top-k 20 \
              --top-p 0.95 \
              --presence-penalty 0.0 \
              --repeat-penalty 1.0 \
              --reasoning on \
              --reasoning-preserve \
              --chat-template-kwargs '{\"reasoning-effort\": \"xhigh\"}' \
              --port \${PORT}";
        };

        # Qwen4-35B-A3B (qwen4exp MoE, 35B/3B-active + 20B n-gram engram +
        # 2B MTP, image-text-to-text, native 1M ctx). UD-IQ4_XS = 2 shards,
        # ~32 GB download; shard 2 is the engram, kept on SSD via mmap +
        # lazy-mode + CPU tensor override. MTP head is built into the quant
        # (no -md needed); Unsloth recommends draft-mtp at depth 2.
        # No ${common_args}: --fit aborts when -ot is set, and -ngl auto leaves
        # no VRAM for the MTP draft context. -ngl 36 leaves ~2.7 GiB headroom.
        # Thinking-mode sampling per Unsloth. NOTE: the Qwen4 template kwarg
        # is reasoning_effort (underscore) and this llama.cpp has a native
        # --reasoning-effort flag - NOT the --chat-template-kwargs
        # '{"reasoning-effort":...}' used by the Qwen3.8 entries above.
        "Qwen4-35B-A3B-UD-IQ4_XS" = {
          name = "Qwen4-35B-A3B-UD-IQ4_XS";
          aliases = [
            "qwen4-35b"
            "Qwen4-35B-A3B"
          ];
          cmd = "\${binary} \
              -m \${models_dir}/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf \
              -ngl 36 --no-webui \
              --ctx-size 262144 \
              --kv-unified \
              -fa on --jinja \
              --cache-ram -1 \
              --cache-type-k q4_0 \
              --cache-type-v q4_0 \
              --load-mode mmap \
              --lazy-mode on \
              -ot per_layer_token_embd=CPU \
              --mmproj \${models_dir}/Qwen4-35B-A3B-mmproj-BF16.gguf \
              --no-mmproj-offload \
              --spec-type draft-mtp \
              --spec-draft-n-max 2 \
              --temp 1.0 \
              --min-p 0.0 \
              --top-k 20 \
              --top-p 0.95 \
              --presence-penalty 0.0 \
              --repeat-penalty 1.0 \
              --reasoning on \
              --reasoning-preserve \
              --reasoning-effort xhigh \
              --port \${PORT}";
        };
      };
    };
  };
}
