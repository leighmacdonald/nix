{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./disk-config.nix
    ./bazarr.nix
    ./cloudflared.nix
    ./exportarr.nix
    #./postgres.nix
    ./jellyfin.nix
    ./jellyseer.nix
    ./lidarr.nix
    ./prowlarr.nix
    ./qbittorrent.nix
    ./radarr.nix
    ./sonarr.nix
    ./secrets.nix

    ../../env/locale.nix
    ../../env/console.nix
    ../../env/disable_services.nix

    ../../users/root.nix
    ../../users/leigh.nix

    ../../modules/documentation.nix
    ../../modules/secrets.nix
    ../../modules/nix.nix
    ../../modules/ipv6-ra-address.nix
    ../../modules/zswap.nix

    ../../services/docker.nix
    ../../services/node_exporter.nix
    ../../services/openssh.nix
    ../../services/tailscale.nix
    ../../services/mpd.nix
    ../../services/fstrim.nix
    ../../services/fwupd.nix
    ../../services/avahi.nix
  ];
  fileSystems = {
    "/storage" = {
      device = "storage";
      fsType = "zfs";
    };

    "/storage/tv" = {
      device = "/dev/disk/by-uuid/1b23fd51-f6bf-42ae-982f-a21a333ce3f2";
      fsType = "ext4";
      depends = [ "/storage" ];
    };

    "/storage/movies" = {
      device = "/dev/disk/by-uuid/7f141dcd-fb90-4ba4-8774-46c06c88fc3d";
      fsType = "ext4";
      depends = [ "/storage" ];
    };


    "/export/storage" = {
      device = "/storage";
      fsType = "none";
      options = [ "bind" ];
      depends = [ "/storage" ];
    };


    "/export/backup" = {
      device = "/backup";
      fsType = "none";
      options = [ "bind" ];
    };
    "/external" = {
      device = "/dev/disk/by-id/usb-Seagate_Expansion_NA8KVQ9C-0:0-part1";
      fsType = "ext4";
      options = [ "noauto" ];
    };
  };

  services = {
    nfs = {
      server = {
        enable = true;
        exports = ''
          /export 192.168.0.0/24(rw,fsid=0,no_subtree_check)
          /export/backup 192.168.0.0/24(rw,nohide,insecure,no_subtree_check)
          /export/storage 192.168.0.0/24(rw,nohide,insecure,no_subtree_check)
          /export/storage/tv 192.168.0.0/24(rw,nohide,insecure,no_subtree_check)
          /export/storage/movies 192.168.0.0/24(rw,nohide,insecure,no_subtree_check)
        '';
      };
    };
  };

  # Hard-bind services to the mount units for the paths they use, so the
  # ZFS pool (/storage) and its child mounts (tv/movies ext4, /export bind
  # mounts) are mounted before these services start. If a mount fails,
  # the dependent services stay down rather than running against bare
  # mountpoint directories.
  systemd.services =
    let
      storageDeps = {
        jellyfin = [ "storage.mount" ];
        qbittorrent = [ "storage.mount" ];
        mpd = [ "storage.mount" ];
        mpdscribble = [ "storage.mount" ];
        seerr = [ "storage.mount" ];
        lidarr = [ "storage.mount" ];
        prowlarr = [ "storage.mount" ];
        sonarr = [
          "storage.mount"
          "storage-tv.mount"
        ];
        radarr = [
          "storage.mount"
          "storage-movies.mount"
        ];
        bazarr = [
          "storage.mount"
          "storage-tv.mount"
          "storage-movies.mount"
        ];
        nfs-server = [
          "storage.mount"
          "export-storage.mount"
          "export-backup.mount"
        ];
        nfs-mountd = [
          "storage.mount"
          "export-storage.mount"
          "export-backup.mount"
        ];
      };
    in
    lib.mapAttrs (_: mounts: {
      after = mounts;
      requires = mounts;
    }) storageDeps;

  boot = {
    supportedFilesystems = [ "zfs" ];
    zfs = {
      forceImportRoot = false;
      extraPools = [
        "storage"
      ];
    };
    kernelModules = [ "kvm-intel" ];
    extraModulePackages = [ ];
    # 8G box that already swaps ~5G under normal media-server load: a bigger
    # compressed pool than the 25% default keeps far more pages off the disk.
    zswap.maxPoolPercent = 35;
    #kernelPackages = pkgs.linuxPackages_;
    initrd = {
      availableKernelModules = [
        "uas"
        "sdhci_pci"
        "xhci_pci"
        "usbhid"
        "nvme"
        "usb_storage"
        "kvm-intel"
        "coretemp"
        "ahci"
        "sd_mod"
      ];
      kernelModules = [ ];
    };
    loader = {
      systemd-boot = {
        enable = true;
        sortKey = "a";
        configurationLimit = 5;
        memtest86 = {
          sortKey = "c";
          enable = true;
        };
        netbootxyz = {
          sortKey = "d";
          enable = true;
        };
        edk2-uefi-shell = {
          sortKey = "e";
          enable = true;
        };
      };
      efi.canTouchEfiVariables = true;
      grub.enable = false;
    };
  };
  hardware = {
    cpu = {
      intel = {
        updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        sgx.provision.enable = true;
      };
      x86.msr.enable = true;
    };
    # https://wiki.nixos.org/wiki/Intel_Graphics
    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        intel-media-driver
        intel-media-sdk
        intel-compute-runtime-legacy1
      ];
    };
  };
  stylix = {
    enable = true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/gruvbox-material-dark-hard.yaml";
  };

  hardware = {
    bluetooth.enable = false;
    enableAllFirmware = false;
  };
  networking = {
    hostName = "rupert";
    hostId = "0a2c4f84";
    enableIPv6 = true;
    wireless.enable = false;
    # The ISP router does not offer SLAAC (RA has autonomous=off) and its
    # DHCPv6 server answers "No addresses available for this interface", so
    # the global address is taken from the on-link /64 in the RA by
    # ../../modules/ipv6-ra-address.nix. It used to be hardcoded here, which
    # silently blackholed IPv6 after the ISP renumbered the prefix.
    # Keep RS enabled so dhcpcd installs the RA default route.
    dhcpcd.IPv6rs = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [
        22
        2049
        6006
        5050
        6600
        8337
      ];
      allowedUDPPorts = [ 27715 ];
    };
  };

  ipv6ra = {
    enable = true;
    interface = "eno1";
    hostSuffix = "201";
  };

  nixpkgs = {
    hostPlatform = lib.mkForce "x86_64-linux";
    config = {
      allowUnfree = false;
      permittedInsecurePackages = [
        "python3.13-beets-2.5.1"
        "intel-media-sdk-23.2.2"
      ];
    };
  };

  nix.settings.post-build-hook = null;

  documentation.enable = false;
}
