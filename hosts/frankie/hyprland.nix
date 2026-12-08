{
  pkgs,
  pkgsUnstable,
  inputs,
  lib,
  ...
}: let
  # Same OSD target/outputs as programs/sway.nix
  osd_display = "DP-3";
  osd_player = "mpd";
  terminal = "${pkgsUnstable.foot}/bin/foot";
  menu = "rofi -show drun -show-icons";
  # sway: Mod+Shift+s (slurp -> grim -> save+clipboard)
  screenshot = ''
    selection=$(slurp -d) && grim -g "$selection" - | tee ~/screenshots/$(date +%Y-%m-%d_%H-%M-%S).png | wl-copy
  '';
  # sway: Mod+1..0 workspaces, Mod+Shift+1..0 move container to workspace
  workspaceBinds =
    builtins.concatMap (
      w: [
        "$mod, ${w}, workspace, ${w}"
        "$mod SHIFT, ${w}, movetoworkspace, ${w}"
      ]
    ) [
      "1"
      "2"
      "3"
      "4"
      "5"
      "6"
      "7"
      "8"
      "9"
      "0"
    ];
in {
  stylix.targets.hyprland.enable = true;

  # Wallpapers per output, mirroring sway's `bg = "... fill"` set.
  services.hyprpaper = {
    enable = true;
    settings = {
      ipc = "on";
      splash = false;
      preload = [
        "${inputs.self}/wallpaper/pillars-vertical-4k.jpg"
        "${inputs.self}/wallpaper/wp8280844-nasa-4k-wallpapers.jpg"
        "${inputs.self}/wallpaper/RosetteNebula-1080.png"
      ];
      wallpaper = [
        {
          monitor = "DP-1";
          path = "${inputs.self}/wallpaper/pillars-vertical-4k.jpg";
          fit_mode = "fill";
        }
        {
          monitor = "HDMI-A-1";
          path = "${inputs.self}/wallpaper/pillars-vertical-4k.jpg";
          fit_mode = "fill";
        }
        {
          monitor = "DP-2";
          path = "${inputs.self}/wallpaper/wp8280844-nasa-4k-wallpapers.jpg";
          fit_mode = "fill";
        }
        {
          monitor = "DP-3";
          path = "${inputs.self}/wallpaper/RosetteNebula-1080.png";
          fit_mode = "fill";
        }
      ];
    };
  };

  wayland.windowManager.hyprland = {
    enable = true;
    # sway config is hyprlang-equivalent territory; keep it explicit so the
    # generated file is ~/.config/hypr/hyprland.conf.
    configType = "hyprlang";
    package = pkgs.hyprland;
    portalPackage = pkgs.xdg-desktop-portal-hyprland;
    systemd = {
      enable = true;
      xdgAutostart = true;
      variables = ["--all"];
    };

    settings = {
      "$mod" = "SUPER";
      "$terminal" = terminal;
      "$menu" = menu;
      "$osd" = "${pkgs.swayosd}/bin/swayosd-client --monitor ${osd_display}";
      "$osdPlayer" = "${pkgs.swayosd}/bin/swayosd-client --monitor ${osd_display} --player=${osd_player}";
      "$screenshot" = screenshot;

      ####################################################################
      # Outputs / workspaces - identical geometry to programs/sway.nix
      # sway transform 270 => hyprland transform 3, sway 90 => 1.
      ####################################################################
      monitor = [
        "DP-1,2560x1440@59.95,6400x680,1,transform,3"
        "HDMI-A-1,2560x1440@59.95,1120x680,1,transform,1"
        "DP-2,3840x2160@144,2560x1080,1"
        "DP-3,1920x1080@119.98,3507x0,1"
        ",preferred,auto,1"
      ];

      workspace = [
        "1, monitor:HDMI-A-1"
        "2, monitor:DP-2"
        "3, monitor:DP-1"
        "4, monitor:DP-3"
      ];

      general = {
        layout = "dwindle";
        # sway: window.border = 1, no gaps
        border_size = 1;
        gaps_in = 0;
        gaps_out = 0;
        # sway: DP-2 allow_tearing = yes
        allow_tearing = true;
        # stylix overrides col.active_border / col.inactive_border
        resize_on_border = true;
      };

      decoration = {
        # sway has no client-side rounding
        rounding = 0;
        drop_shadow = false;
      };

      dwindle = {
        # behave more like sway/i3: keep the split direction of the parent
        preserve_split = true;
        force_split = 2;
      };

      misc = {
        disable_hyprland_logo = true;
        disable_splash = true;
        force_default_wallpaper = 0;
        vfr = true;
      };

      input = {
        # sway: type:pointer accel_profile flat, pointer_accel 0
        accel_profile = "flat";
        sensitivity = 0;
      };

      ####################################################################
      # Keybinds - one-for-one with programs/sway.nix
      ####################################################################
      bind = [
        # sway: Mod+Return / Mod+d
        "$mod, Return, exec, $terminal"
        "$mod, D, exec, $menu"

        # sway: Mod+Shift+q
        "$mod SHIFT, Q, killactive,"

        # sway: Mod+h/j/k/l and Mod+arrows -> focus
        "$mod, H, movefocus, l"
        "$mod, J, movefocus, d"
        "$mod, K, movefocus, u"
        "$mod, L, movefocus, r"
        "$mod, left, movefocus, l"
        "$mod, down, movefocus, d"
        "$mod, up, movefocus, u"
        "$mod, right, movefocus, r"

        # sway: Mod+Shift+h/j/k/l and Mod+Shift+arrows -> move
        "$mod SHIFT, H, movewindow, l"
        "$mod SHIFT, J, movewindow, d"
        "$mod SHIFT, K, movewindow, u"
        "$mod SHIFT, L, movewindow, r"
        "$mod SHIFT, left, movewindow, l"
        "$mod SHIFT, down, movewindow, d"
        "$mod SHIFT, up, movewindow, u"
        "$mod SHIFT, right, movewindow, r"

        # sway: Mod+b splith, Mod+v splitv. Hyprland (dwindle) only has a
        # toggle, so both keys toggle the split direction.
        "$mod, B, togglesplit,"
        "$mod, V, togglesplit,"

        # sway: Mod+f fullscreen toggle
        "$mod, F, fullscreen, 0"

        # sway: Mod+Shift+space floating toggle
        "$mod SHIFT, space, togglefloating,"

        # sway: Mod+w layout tabbed -> grouped (tabbed) windows
        "$mod, W, togglegroup,"

        # sway: Mod+r mode resize (see submaps below)
        "$mod, R, submap, resize"

        # sway: Mod+Shift+minus move scratchpad, Mod+minus scratchpad show
        "$mod SHIFT, minus, movetoworkspacesilent, special:scratchpad"
        "$mod, minus, togglespecialworkspace, scratchpad"

        # sway: Mod+Shift+c reload
        "$mod SHIFT, C, exec, hyprctl reload"

        # sway: Mod+Shift+e exec uwsm stop
        "$mod SHIFT, E, exit,"

        # sway: Mod+Shift+s screenshot
        "$mod SHIFT, S, exec, $screenshot"

        # sway: Mod+f11 / Mod+f12 nvidia power limit
        "$mod, F11, exec, lact power-limit set 150"
        "$mod, F12, exec, lact power-limit set 479"

        # sway: XF86 audio/media keys via swayosd-client
        ", XF86AudioRaiseVolume, exec, $osd --output-volume raise"
        ", XF86AudioLowerVolume, exec, $osd --output-volume lower"
        ", XF86AudioMute, exec, $osd --output-volume mute-toggle"
        ", XF86AudioMicMute, exec, $osd --input-volume mute-toggle"
        ", XF86AudioPlay, exec, $osdPlayer --playerctl play-pause"
        ", XF86AudioNext, exec, $osdPlayer --playerctl next"
        ", XF86AudioPrev, exec, $osdPlayer --playerctl prev"

        # sway: bindsym --whole-window BTN_EXTRA -> mute mic (mouse:275)
        ", mouse:275, exec, wpctl set-mute @DEFAULT_SOURCE@ toggle"

        # scroll through workspaces (sway has this on the bar/Mod+scroll too)
        "$mod, mouse_down, workspace, e+1"
        "$mod, mouse_up, workspace, e-1"
      ]
      ++ workspaceBinds;
    };

    # sway: Mod+r -> resize mode
    submaps.resize.settings = {
      bind =
        [
          ", right, resizeactive, 10 0"
          ", left, resizeactive, -10 0"
          ", up, resizeactive, 0 -10"
          ", down, resizeactive, 0 10"
          ", l, resizeactive, 10 0"
          ", h, resizeactive, -10 0"
          ", k, resizeactive, 0 -10"
          ", j, resizeactive, 0 10"
        ]
        ++ lib.lists.forEach [ "escape" "Return" ] (k: ", ${k}, submap, reset");
    };
  };
}
