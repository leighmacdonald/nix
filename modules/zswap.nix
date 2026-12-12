{ lib, ... }:
{
  # zswap = compressed write-back cache in front of the on-disk swapfile.
  #
  # Swap pages are compressed (zstd) into a zsmalloc pool held in RAM
  # ("frontswap"); only incompressible pages, or pages pushed out of the pool by
  # writeback/the shrinker, ever reach the swapfile. Swap *capacity* is still the
  # disko swapfile, so total swap is unchanged (32G frankie / 16G rupert).
  #
  # zswap is preferred over zram here: zram would carve a fixed slice out of
  # physical RAM that can never be given back, which is painful on RAM-hungry
  # workloads (llama-swap, nix builds on frankie) and on rupert's 8G. zram also
  # caps usable swap at the compressed device size, far below the swapfiles.
  #
  # Never enable zramSwap on the same host, nixpkgs asserts against it.
  boot.zswap = {
    enable = true;
    compressor = "zstd";
    zpool = "zsmalloc";
    maxPoolPercent = lib.mkDefault 25;
    acceptThresholdPercent = 90;
    shrinkerEnabled = true;
  };
}
