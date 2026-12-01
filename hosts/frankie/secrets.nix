{ username, ... }:
{
  sops.secrets = {
    # Read by the runtime GitHub MCP wrapper as the user, not root.
    gh_pat_general = {
      owner = username;
      mode = "0400";
    };
    gh_pat_tools = { };
    hf_token = { };
    opencode_env = {
      path = "/etc/opencode/envfile";
      owner = username;
    };
    opencode_key = {
      path = "/home/${username}/.config/opencode/apikey";
      owner = username;
    };
    llama_env = {
      path = "/etc/llama-swap/envfile";
      owner = username;
    };
  };
}
