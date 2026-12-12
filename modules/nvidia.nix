{
  config,
  ...
}:
let
  # NVIDIA Vulkan developer beta 621.73.03 (released 2026-12-04), i.e. one branch
  # ahead of the 620.73.04 production driver. nixpkgs' own `beta` attr is the much
  # older 595.45.04, so the driver is spelled out here via mkDriver, following the
  # shape of nixpkgs' `vulkan_beta` entry.
  #
  # The Vulkan beta tarball carries no nvidia-settings / nvidia-persistenced, so
  # those are taken from the matching GA release (620.73.04).
  # Rollback: `package = config.boot.kernelPackages.nvidiaPackages.latest;`
  nvidiaVulkanBeta = config.boot.kernelPackages.nvidiaPackages.mkDriver rec {
    version = "621.73.03";
    url = "https://developer.nvidia.com/downloads/assets/gameworks/downloads/secure/Vulkan_Beta_Drivers/NVIDIA-Linux-x86_64-${version}.run";
    sha256_64bit = "sha256-6BMOyidgtlMPh8lIjHpR2RcEmDPtK8eeHEe6pcsgkC8=";
    openSha256 = "sha256-xt20WoLREf8NGoK9uIcHsMrHvoTInQWqE+Dn3X0U+d0=";
    settingsVersion = "620.73.04";
    settingsSha256 = "sha256-Wrv0F7Eo9X/0Xv5DclI9aIe3FcRtbu9okQJuWBjL8es=";
    persistencedVersion = "620.73.04";
    persistencedSha256 = "sha256-QOndl1q7veD5aB6AfEe0/K2QHR8+ftLsei/aQrUCN3Q=";
  };
in
{
  hardware = {
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true; # steam.... :(
    };
    nvidia = {
      modesetting.enable = true;
      #powerManagement.finegrained = true;
      open = true;
      package = nvidiaVulkanBeta;
    };
    # nvidia-container-toolkit.enable = true;
  };

  services = {
    xserver = {
      autorun = false;
      videoDrivers = [ "nvidia" ];
    };
  };
}
