{
  pkgs,
  pkgsUnstable,
  inputs,
  config,
  lib,
  ...
}: let
  osd_display = "DP-3";
  osd_player = "mpd";
  # swayidle is started for graphical-session.target and therefore also runs
  # under hyprland (see hosts/frankie/hyprland.nix), so pick the right IPC.
  dpms = pkgs.writeShellScript "dpms" ''
    if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
      exec ${pkgs.hyprland}/bin/hyprctl dispatch dpms "$1"
    else
      exec ${pkgs.sway}/bin/swaymsg "output * dpms $1"
    fi
  '';
in {
  services.swayidle = {
    enable = true;
    systemdTargets = ["graphical-session.target"];
    timeouts = [
      #{
      #        timeout = 300;
      #        command = "${pkgs.swaylock}/bin/swaylock -f -c 000000";
      #      }
      {
        timeout = 330;
        command = "${pkgs.playerctl}/bin/playerctl pause; ${dpms} off";
        resumeCommand = "${dpms} on";
      }
    ];
    #    events = [
    #      {
    #        event = "before-sleep";
    #        command = "${pkgs.swaylock}/bin/swaylock -f -c 000000";
    #      }
    #    ];
  };
  services.swayosd = {
    enable = true;
    # OSD Margin from the top edge, 0.5 would be the screen center. May be from 0.0 - 1.0.
    topMargin = 0.9;
    # For a custom stylesheet file.
    #stylePath = "/etc/xdg/swayosd/style.css";
  };
  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    x11 = {
      enable = true;
      defaultCursor = "Adwaita";
    };

    sway.enable = true;
  };
  stylix.targets.sway = {
    enable = true;
  };
  wayland.windowManager.sway = {
    package = pkgs.sway;
    systemd = {
      enable = true;
      xdgAutostart = true;
      variables = ["--all"];
    };
    enable = true;
    checkConfig = false;
    wrapperFeatures.gtk = true; # Fixes common issues with GTK 3 apps
    extraConfig = ''
      bindsym --whole-window BTN_EXTRA exec wpctl set-mute @DEFAULT_SOURCE@ toggle
    '';
    config = {
      bars = []; # Disables default bar
      modifier = "Mod4";
      menu = "rofi -show drun -show-icons";
      #terminal = "kitty";
      terminal = "${pkgsUnstable.foot}/bin/foot";
      #terminal = "${pkgsUnstable.ghostty}/bin/ghostty +new-window";
      window = {
        border = 1;
        titlebar = false;
        hideEdgeBorders = "smart_no_gaps";
        # commands = [
        #   {
        #     command = "floating enable";
        #     criteria = {
        #       class = "tf_linux64";
        #     };
        #   }
        # ];
      };
      keybindings = let
        modifier = config.wayland.windowManager.sway.config.modifier;
      in
        lib.mkOptionDefault {
          "${modifier}+Shift+e" = "exec uwsm stop";
          "${modifier}+Shift+s" = "exec selection=$(slurp -d) && grim -g \"$selection\" - | tee ~/screenshots/$(date +%Y-%m-%d_%H-%M-%S).png | wl-copy";
          "${modifier}+f11" = "exec lact power-limit set 150";
          "${modifier}+f12" = "exec lact power-limit set 479";
          "XF86AudioRaiseVolume" = "exec swayosd-client --monitor ${osd_display} --output-volume raise";
          "XF86AudioLowerVolume" = "exec swayosd-client --monitor ${osd_display} --output-volume lower";
          "XF86AudioMute" = "exec swayosd-client --monitor ${osd_display} --output-volume mute-toggle";
          "XF86AudioMicMute" = "exec swayosd-client --monitor ${osd_display} --input-volume mute-toggle";
          "XF86AudioPlay" = "exec swayosd-client --monitor ${osd_display} --player=${osd_player} --playerctl play-pause";
          "XF86AudioNext" = "exec swayosd-client --monitor ${osd_display} --player=${osd_player} --playerctl next";
          "XF86AudioPrev" = "exec swayosd-client --monitor ${osd_display} --player=${osd_player} --playerctl prev";
        };
      input = {
        "type:pointer" = {
          accel_profile = "flat";
          pointer_accel = "0";
        };
      };

      output = {
        "DP-1" = {
          mode = "2560x1440@59.95Hz";
          position = "6400 680";
          scale = "1.0";
          transform = "270";
          bg = "${inputs.self}/wallpaper/pillars-vertical-4k.jpg fill";
        };
        "HDMI-A-1" = {
          mode = "2560x1440@59.95Hz";
          position = "1120 680";
          scale = "1.0";
          transform = "90";
          bg = "${inputs.self}/wallpaper/pillars-vertical-4k.jpg fill";
        };
        "DP-2" = {
          mode = "3840x2160@144.0Hz";
          position = "2560 1080";
          allow_tearing = "yes";
          max_render_time = "off";
          scale = "1.0";
          bg = "${inputs.self}/wallpaper/wp8280844-nasa-4k-wallpapers.jpg fill";
        };
        "DP-3" = {
          mode = "1920x1080@119.98Hz";
          position = "3507 0";
          scale = "1.0";
          bg = "${inputs.self}/wallpaper/RosetteNebula-1080.png fill";
        };
      };
      workspaceOutputAssign = [
        {
          workspace = "1";
          output = "HDMI-A-1";
        }
        {
          workspace = "2";
          output = "DP-2";
        }
        {
          workspace = "3";
          output = "DP-1";
        }
        {
          workspace = "4";
          output = "DP-3";
        }
      ];
      # startup = {
      #   set_primary = {
      #     always = true;
      #     command = "xrandr --output DP-2 --primary";
      #   };
      #   # Launch Firefox on start
      #   firefox = {
      #     command = "firefox";
      #     always = true;
      #   };
      #   keepassxc = {
      #     command = "keepassxc";
      #     always = true;
      #   };
      # };
    };
  };
}
