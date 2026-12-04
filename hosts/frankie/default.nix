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

    ../../services/fwupd.nix
    ../../services/avahi.nix
    ../../services/docker.nix
    ../../services/node_exporter.nix
    ../../services/openssh.nix
    ../../services/ssh-agent.nix
    ../../services/tailscale.nix
  ];
  programs.ydotool = {
    enable = true;
    group = "lusers";
  };
  hardware.uinput.enable = true;
  services.udev.extraRules = ''
    KERNEL=="uinput", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"
  '';
  # fix password not working
  security.pam.services.swaylock = { };
  security.polkit.enable = true;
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
