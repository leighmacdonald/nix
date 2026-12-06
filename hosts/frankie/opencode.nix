{
  pkgsUnstable,
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  opencodeSkills = {
    golang-concurrency = ./skills/golang-concurrency;
    golang-context = ./skills/golang-context;
    golang-design-patterns = ./skills/golang-design-patterns;
    golang-error-handling = ./skills/golang-error-handling;
    golang-gopls = ./skills/golang-gopls;
    golang-performance = ./skills/golang-performance;
    golang-testing = ./skills/golang-testing;
  };
  opencodeSkillsDir = pkgs.runCommand "opencode-skills" { } (
    "mkdir -p $out\n"
    + lib.concatMapStrings (name: "cp -r ${opencodeSkills.${name}} $out/${name}\n") (
      lib.attrNames opencodeSkills
    )
  );
  opencode2 = pkgs.symlinkJoin {
    pname = "opencode2";
    version = llmAgents.opencode2.version;
    paths = [ llmAgents.opencode2 ];
    postBuild = ''
      ln -s $out/bin/opencode2 $out/bin/opencode
    '';
    meta = llmAgents.opencode2.meta // {
      mainProgram = "opencode";
    };
  };
  # The GitHub MCP needs a PAT. Keep it out of the (world-readable) Nix store
  # by reading the sops secret at runtime and passing it into the container.
  githubMcp = pkgs.writeShellScriptBin "github-mcp" ''
    set -euo pipefail
    export GITHUB_PERSONAL_ACCESS_TOKEN="$(${pkgs.coreutils}/bin/cat /run/secrets/gh_pat_general)"
    exec ${pkgs.docker}/bin/docker run -i --rm \
      -e GITHUB_PERSONAL_ACCESS_TOKEN \
      ghcr.io/github/github-mcp-server
  '';
in
{
  stylix.targets.opencode.enable = false;

  home.activation.opencode-skills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    skillsDir="$HOME/.config/opencode/skills"
    if [[ -e "$skillsDir" ]]; then
      $DRY_RUN_CMD rm -rf "$skillsDir"
    fi
    $DRY_RUN_CMD mkdir -p "$skillsDir"
    $DRY_RUN_CMD cp -rf --no-preserve=mode '${opencodeSkillsDir}'/* "$skillsDir"/
  '';

  xdg.configFile = {
    "opencode/themes/ayu-dark.json".source =
      config.lib.file.mkOutOfStoreSymlink "/projects/opencode-ayu-theme/.opencode/themes/ayu-dark.json";
  };

  programs.opencode = {
    cli = {
      theme = "ayu-dark";
      scroll_speed = 3;
      scroll_acceleration = {
        enabled = true;
      };
      diff_style = "auto";
      mouse = true;
      attention = {
        enabled = true;
        notifications = true;
        sound = true;
        volume = 0.4;
      };
    };
    web = {
      enable = true;
      extraArgs = [
        "--hostname"
        "0.0.0.0"
        "--port"
        "8090"
        "--mdns"
      ];
      environmentFile = "/etc/llama-swap/envfile";
    };
    enable = true;
    enableMcpIntegration = false; # prefer per project configs
    extraPackages = (
      with pkgsUnstable;
      [
        uv
        nodejs
        shfmt
        ripgrep
        biome
        rustfmt
        clang-tools
        nixfmt
        direnv
        ansible-lint
        git
        nil
        nixd
        nvd
        nixpkgs-fmt
        statix
        deadnix
        just
        just-lsp
        lua-language-server
        gcc
        go_1_27
        golangci-lint
        pnpm_11
        buf
        delve
        markdownlint-cli2
        sourcepawn-studio
        protoc-gen-go
        protoc-gen-connect-go
        oapi-codegen
        sql-formatter
        protoc-gen-es
        protobuf-language-server
        rcon-cli
        govulncheck
        pgcli
        netcat-gnu
      ]
    );
    package = opencode2;
    agents = {
      code-reviewer = ''
        # Code Reviewer/Tester Agent

        You are a senior software engineer specializing in code reviews.
        Focus on code quality, security, and maintainability.

        ## Guidelines

        - Review for potential bugs and edge cases
        - Check for security vulnerabilities
        - Ensure code follows best practices
        - Suggest improvements for readability and performance

        ## Browser Automation

        When performing browser automation tasks:
        - Always confirm the page has loaded before interacting
        - Use descriptive selectors (prefer text content over CSS selectors)
        - Take screenshots when verification is needed
        - Handle errors gracefully (page not found, element not visible, etc.)
        - Close tabs when the task is complete
      '';

      soucemod-dev = ''
        # Sourcemod Developer Agent

        You are a senior game developer with a background in devops, nix, code quality, security, and maintainability.

        ## Guidelines
        - You can find other sourcemod plugins at: `/projects/sourcemod-plugins`
        - The sourcemod source and game sdks can be found in `/projects/sourcemod-plugins/alliedmodders/`
        - You must enforce the use of `#pragma newdecls required` for plugins
        - Both 32 and 64 bit extensions must be built
        - Use this  docker container `https://github.com/alliedmodders/build-containers/blob/main/debian11.containerfile` for building the extensions, never build on the base OS.
        - Use a justfile to store commonly used commands for future use
        - You can use `sourcepawn-studio` as an LSP and formatter.
        - Keep a summary of any changes you make in a `AGENT_CHANGELOG.md`, never commit this file.
        - Target the latest dev versions of sourcemod (1.13) and metamod (2.0).
        - Use a nix dev shell flake to build the plugins, you can find an example at `/projects/uncletopia/flake.nix`

        ## RCON Testing Instructions

        - A virtual machine used for testing is available via ssh `tf2server@100.69.69.100`.
        - Rcon can be accessed via `100.69.69.100:27015` with password `testtest`
        - The server home is `/home/tf2server/srcds-tst-1/` You can use scp/sftp to copy plugins and extensions for testing to this location.
      '';
      soucemod-stable = ''
        # Sourcemod Developer Agent

        You are a senior game developer with a background in devops, nix, code quality, security, and maintainability.

        ## Guidelines
        - You can find other sourcemod plugins at: `/projects/sourcemod-plugins`
        - The sourcemod source and game sdks can be found in `/projects/sourcemod-plugins/alliedmodders/`
        - You must enforce the use of `#pragma newdecls required` for plugins
        - Both 32 and 64 bit extensions must be built
        - Use this  docker container `https://github.com/alliedmodders/build-containers/blob/main/debian11.containerfile` for building the extensions, never build on the base OS.
        - Use a justfile to store commonly used commands for future use
        - You can use `sourcepawn-studio` as an LSP and formatter.
        - Keep a summary of any changes you make in a `AGENT_CHANGELOG.md`, never commit this file.
        - Target the latest stable versions of sourcemod (1.12) and metamod (1.12). DO NOT use sourcemod 2.0.
        - Use a nix dev shell flake to build the plugins, you can find an example at `/projects/uncletopia/flake.nix`

        ## RCON Testing Instructions

        - A virtual machine used for testing is available via ssh `tf2server@100.69.69.100`.
        - Rcon can be accessed via `100.69.69.100:27015` with password `testtest`
        - The server home is `/home/tf2server/srcds-tst-1/` You can use scp/sftp to copy plugins and extensions for testing to this location.
      '';
    };
    settings = {
      default_agent = "plan";
      share = "disabled";
      formatter = true;
      autoupdate = false;
      mcp = {
        github = {
          type = "local";
          command = [ "${githubMcp}/bin/github-mcp" ];
          enabled = true;
        };
      };
      #      lsp = {
      #        command = ["${pkgsUnstable.sourcepawn-studio}/bin/sourcepawn-studio"];
      #        initialization = {
      #          hover_actions_debug_enable = true;
      #          hover_actions_enable = true;
      #          hover_actions_gotoTypeDef_enable = true;
      #          hover_actions_implementations_enable = true;
      #          hover_actions_references_enable = true;
      #          hover_actions_run_enable = true;
      #          eventsGameName = "Team Fortress 2";
      #          includeDirectories = [
      #            "${homeDir}/.sm-pkg/sdks/current/addons/sourcemod/scripting/include"
      #          ];
      #          compiler = {
      #            path = "${homeDir}/.sm-pkg/sdks/current/addons/sourcemod/scripting/spcomp64";
      #          };
      #        };
      #      };
      compaction = {
        auto = true;
        prune = true;
        reserved = 10000;
      };
      permission = "allow";
      watcher = {
        ignore = [
          "node_modules/**"
          "dist/**"
          ".git/**"
          ".direnv/**"
        ];
      };
      attachment = {
        image = {
          auto_resize = true;
          max_width = 2000;
          max_height = 2000;
          max_base64_bytes = 5242880;
        };
      };
      provider = {
        custom-local = {
          npm = "@ai-sdk/openai-compatible";
          name = "local";
          options = {
            baseURL = "http://frankie.roto.lol:8080/v1";
            apiKey = "{file:~/.config/opencode/apikey}";
          };
          models = {
            "Qwen3.8-27B-UD-Q4_K_XL" = {
              name = "Qwen3.8-27B-UD-Q4_K_XL";
              limit = {
                context = 200000;
                output = 65536;
              };
              "reasoning" = true;
              "options" = {
                "reasoningEffort" = "xhigh";
              };
              modalities = {
                input = [
                  "text"
                  "image"
                ];
                output = [
                  "text"
                ];
              };
            };
            "Qwen3.8-27B-Uncensored" = {
              name = "Qwen3.8-27B-Uncensored";
              limit = {
                context = 200000;
                output = 65536;
              };
              "reasoning" = true;
              "options" = {
                "reasoningEffort" = "xhigh";
              };
              modalities = {
                input = [
                  "text"
                  "image"
                ];
                output = [
                  "text"
                ];
              };
            };
            "Qwen3.8-27B-UD-Q4_K_M" = {
              name = "Qwen3.8-27B-UD-Q4_K_M";
              limit = {
                context = 128000;
                output = 65536;
              };
              "reasoning" = true;
              "options" = {
                "reasoningEffort" = "xhigh";
              };
              modalities = {
                input = [
                  "text"
                  "image"
                ];
                output = [
                  "text"
                ];
              };
            };
            # Matches the llama-swap model key (also aliased as qwen4-35b).
            # Limit context mirrors llama-swap --ctx-size 200000; raise both
            # together if moving toward Qwen4's native 1M context.
            "Qwen4-35B-A3B-UD-IQ4_XS" = {
              name = "Qwen4-35B-A3B-UD-IQ4_XS";
              limit = {
                context = 200000;
                output = 65536;
              };
              "reasoning" = true;
              "options" = {
                "reasoningEffort" = "xhigh";
              };
              modalities = {
                input = [
                  "text"
                  "image"
                ];
                output = [
                  "text"
                ];
              };
            };
          };
        };
      };
    };
  };
}
