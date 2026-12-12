{
  username,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./audio.nix
    ./android.nix
    ./boot.nix
    ./disko.nix
    ./hardware.nix
    ./home-manager.nix
    ./network.nix
    ./nixpkgs.nix
    ./programs.nix
    ./persistence.nix
    ./secrets.nix
    ./stylix.nix
    ./virt.nix
    ./services.nix
    #./ollama.nix
    ./llama-cpp.nix
    #./rtk.nix

    ../../env/locale.nix
    ../../env/console.nix
    ../../env/disable_services.nix
    ../../env/no-sudo-pass.nix

    ../../users/leigh.nix

    ../../fs/nfs-mounts.nix

    ../../programs/nh.nix

    ../../modules/documentation.nix
    ../../modules/fonts.nix
    ../../modules/nix-ld.nix
    ../../modules/nvidia.nix
    ../../modules/stylix.nix
    ../../modules/secrets.nix
    ../../modules/unfree.nix
    ../../modules/nix.nix
    ../../modules/ipv6-ra-address.nix
    ../../modules/zswap.nix

    ../../services/fwupd.nix
    ../../services/avahi.nix
    ../../services/docker.nix
    ../../services/node_exporter.nix
    ../../services/openssh.nix
    ../../services/ssh-agent.nix
    ../../services/tailscale.nix
  ];
  # TF2 Cmd line
  #  LD_PRELOAD=  gamescope --force-grab-cursor  -W 3840 -H 2160 -- env LD_PRELOAD="$LD_PRELOAD"  %command%
  services.scx-loader = {
    enable = true;
    schedsPackages = [ pkgs.scx.full ];
    config.default_sched = "scx_lavd";
  };
  programs.ydotool = {
    enable = true;
    group = "lusers";
  };
  # created by programs.gamemode on hosts with it enabled
  users.users.${username}.extraGroups = [ "gamemode" ];
  # Secondary window manager next to sway. The home-manager config lives in
  # hosts/frankie/hyprland.nix; this registers the session + portals only.
  programs.hyprland = {
    enable = true;
    withUWSM = false;
  };
  hardware.uinput.enable = true;
  services.udev.extraRules = ''
    KERNEL=="uinput", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"
  '';
  # fix password not working
  security.pam.services.swaylock = { };
  security.polkit.enable = true;
  # File pickers, screencast, screenshots and the permission store for both
  # graphical sessions. programs.hyprland already registers the hyprland portal;
  # sway is configured through home-manager only, so its portal backend and
  # interface mapping are wired up here.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-wlr ];
    config.sway = {
      # Use the gtk portal for everything except the wlr-specific interfaces.
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = "wlr";
      "org.freedesktop.impl.portal.Screenshot" = "wlr";
      # gtk's Inhibit portal always answers success, which breaks idle-inhibit
      # in firefox because sway/wlr never implements it.
      "org.freedesktop.impl.portal.Inhibit" = "none";
    };
  };
  # TODO remove
  nixpkgs.config.permittedInsecurePackages = [
    "python3.14-vllm-0.16.0"
    "pnpm-9.15.9"
    "ladybird-0-unstable-2026-06-05"
  ];
  programs.neovim = {
    enable = true;
    # nvim's own NixOS module uses the deprecated `pkgs.system` alias, which
    # prints an evaluation warning. Select the package by host platform here
    # instead; the resulting derivation is identical.
    package = inputs.nvim.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };
  # Skip initial login since we enter key for FDE anyways.
  services.getty = {
    autologinUser = username;
    autologinOnce = true;
  };
}
