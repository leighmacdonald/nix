{pkgs, ...}: {
  environment = {
    pathsToLink = [
      "/share/applications"
      "/share/xdg-desktop-portal"
    ];
    systemPackages = with pkgs; [
      killall
      wget
      home-manager
      aspell
      nfs-utils
      unzip
      unrar
      glaze
      pkg-config
      qgis
      openssl
      git
      xrandr
      vulkan-tools
      atop
      cudatoolkit
      xdg-desktop-portal-gtk
      e2fsprogs
      x11_ssh_askpass
      #system76-keyboard-configurator
      android-studio
      just
    ];
  };
  programs = {
    # gamemoded + gamemoderun (performance governor, niceness, scheduler tweaks)
    gamemode = {
      enable = true;
      settings = {
        general = {
          renice = 10;
        };
      };
    };
    appimage = {
      enable = true;
      binfmt = true;
    };
    steam = {
      enable = true;
      extraCompatPackages = with pkgs; [
        proton-ge-bin
      ];

      extraPackages = with pkgs; [
        gamescope
        # gamemoderun inside the Steam runtime / Proton prefixes so
        # `gamemoderun %command%` works in launch options.
        gamemode
        # MangoHud inside the Steam runtime / Proton prefixes so
        # `mangohud %command%` works in launch options.
        mangohud
      ];
      extest.enable = true;
      gamescopeSession = {
        enable = true;
      };
      protontricks.enable = true;
      #remotePlay.openFirewall= true;
    };
    uwsm = {
      enable = true;
      waylandCompositors = {
        #sway = {
        #          prettyName = "Sway";
        #          comment = "Sway compositor managed by UWSM";
        #          binPath = "${pkgsUnstable.sway}/bin/sway";
        #        };
        # hyprland = {
        #   prettyName = "Hyprland";
        #   comment = "Hyprland compositor managed by UWSM";
        #   binPath = "/run/current-system/sw/bin/Hyprland";
        # };
      };
    };
  };
}
