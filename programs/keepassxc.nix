{
  config,
  lib,
  pkgs,
  ...
}:
let
  # KeepassXC stores its runtime state (recently opened databases,
  # browser-integration keys, window layout) in keepassxc.ini, so the file has to
  # stay writable. home-manager's module would symlink a read-only copy from the
  # nix store over it, silently discarding every runtime change.
  iniFormat = pkgs.formats.ini { };
  seedIni = iniFormat.generate "keepassxc-settings" config.programs.keepassxc.settings;
in
{
  # Take the ini back from the home-manager keepassxc module (see seeding below).
  xdg.configFile."keepassxc/keepassxc.ini".enable = lib.mkForce false;

  # Seed the declarative defaults once, then let KeepassXC own the file so state
  # survives reboots (root is tmpfs) and rebuilds.
  home.activation.keepassxcSeedIni = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ini="$HOME/.config/keepassxc/keepassxc.ini"
    if [ ! -e "$ini" ]; then
      run install -Dm600 ${seedIni} "$ini"
    fi
  '';

  programs = {
    git-credential-keepassxc = {
      enable = true;
      groups = [ "SSH" ];
    };
    # https://github.com/keepassxreboot/keepassxc/blob/647272e9c5542297d3fcf6502e6173c96f12a9a0/src/core/Config.cpp#L49-L223
    keepassxc = {
      enable = true;
      #autostart = true;
      settings = {
        General = {
          AutoGeneratePasswordForNewEntries = true;
          ConfigVersion = 2;
          MinimizeAfterUnlock = true;
        };
        SSHAgent = {
          Enabled = false;
          # UseOpenSSH = true;
          # AuthSockOverride
          # SecurityKeyProviderOverride
        };
        Browser = {
          Enabled = true;
          UpdateBinaryPath = false;
        };
        GUI = {
          ApplicationTheme = "classic";
          CompactMode = true;
          MinimizeOnClose = true;
          MinimizeToTray = true;
          ShowTrayIcon = true;

          TrayIconAppearance = "monochrome-light";
        };

        PasswordGenerator = {
          Length = 20;
        };

        Security = {
          ClearClipboard = false;
          IconDownloadFallback = true;
          LockDatabaseIdle = false;
        };

        FdoSecrets = {
          Enabled = true;
          ShowNotification = false;
          ConfirmAccessItem = false;
        };
      };
    };
  };
}
