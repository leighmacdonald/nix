{ username, ... }:
{
  services.bazarr = {
    enable = true;
    openFirewall = true;
    #dataDir = "/backup/config/bazarr";
    user = username;
    group = "lusers";
    settings = {
      general = {
        port = 6767;
      };
    };
  };
}
