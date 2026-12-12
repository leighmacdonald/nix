{
  username,
  inputs,
  ...
}:
{
  # https://github.com/nix-community/home-manager/issues/322#issuecomment-3662161429
  systemd.services."home-manager-${username}" = {
    preStart = ''
      rm -f "$HOME/.ssh/config"
    '';

    postStart = ''
      cp --remove-destination "$(readlink -f "$HOME/.ssh/config")" "$HOME/.ssh/config"
    '';
  };

  imports = [ inputs.impermanence.nixosModules.impermanence ];
  fileSystems = {
    "/" = {
      device = "none";
      fsType = "tmpfs";
      options = [
        "defaults"
        "size=10%"
        "mode=755"
      ];
    };
    "/persist".neededForBoot = true;
    "/nix".neededForBoot = true;
    "/etc/sops".neededForBoot = true;
  };

  environment.persistence."/persist" = {
    enable = true;
    hideMounts = false;
    directories = [
      "/root/.cache"
      "/var/lib/nixos"
      "/var/lib/docker"
      "/var/log"
      "/var/lib/tailscale"
      "/var/lib/libvirt"
      "/var/lib/rtk-proxy"
      #Permissions incorrect otherwise.
      {
        directory = "/home/${username}/.ssh";
        user = username;
        group = "lusers";
        mode = "0700";
      }
    ];
    files = [
      "/etc/machine-id"
      # Keep the SSH host identity across reboots (root is tmpfs), otherwise
      # ssh-keygen regenerates it and clients see a host key change.
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
    ];
    users.${username} = {
      directories = [
        ".android"
        ".config/mozilla"
        ".config/vesktop"
        # Discord login/session, settings and recent activity.
        ".config/discord"
        # KeePassXC runtime state: recently opened databases, browser-integration
        # keys, window layout. (keepassxc.ini must be a real file, see
        # programs/keepassxc.nix.)
        ".config/keepassxc"
        ".config/mpd"
        ".config/input-remapper-2"
        ".config/obs-studio/"
        ".config/comfy-ui/"
        ".config/D2 Survivors/"
        ".config/opencode"
        ".config/mcp/"
        ".config/gh"
        ".config/discordo"
        ".config/tf-tui"
        ".config/orca"
        ".config/rtk"
        ".config/MusicBrainz"
        "Android"
        ".logseq"
        ".cache"
        ".cargo"
        ".sm-pkg"
        ".steam"
        ".rustup"
        ".pi"
        ".local/share/zed"
        ".local/share/zoxide"
        ".local/share/Steam"
        ".local/share/mpd"
        ".local/share/fish"
        ".local/share/fonts"
        ".local/share/net.lrclib.lrcget"
        ".local/share/QGIS"
        ".vscode"
        ".continue"
        "screenshots"
        "go"
        "Downloads"
        ".config/Code/User"
        ".agents/"
        {
          directory = ".gnupg";
          mode = "0700";
        }
        ".local/share/direnv"
        ".local/state/wireplumber"
      ];
      files = [
        #.local/share/listenbrainz-mpd/submission-cache.sqlite3
        # Select exteral DAC by default
        ".config/wireplumber/default-nodes"
        ".config/jellyfin-tui/config.yaml"
        ".config/gtk-3.0/bookmarks"
        #".config/Code/User/settings.json"
        # Configure / Disable io
        #".local/share/fish/alt_history"
        # ".ssh/authorized_keys"
        ".ssh/known_hosts"
      ];
    };
  };
}
