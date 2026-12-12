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
  osd = "${pkgs.swayosd}/bin/swayosd-client --monitor ${osd_display}";
  osdPlayer = "${pkgs.swayosd}/bin/swayosd-client --monitor ${osd_display} --player=${osd_player}";
  # sway: Mod+Shift+s (slurp -> grim -> save+clipboard). Kept in a script so
  # the shell substitutions survive the compositor config untouched.
  screenshot = pkgs.writeShellScript "screenshot-region" ''
    mkdir -p "$HOME/screenshots"
    selection=$(${pkgs.slurp}/bin/slurp -d) || exit 1
    ${pkgs.grim}/bin/grim -g "$selection" - \
      | tee "$HOME/screenshots/$(date +%Y-%m-%d_%H-%M-%S).png" \
      | ${pkgs.wl-clipboard}/bin/wl-copy
  '';

  # Hyprland >= 0.57 only reads hyprland.lua, so everything below is the Lua
  # API: hl.config() for options, hl.monitor()/hl.workspace_rule() for rules,
  # hl.bind(key, hl.dsp.*(...)) for keybinds.
  lua = lib.generators.mkLuaInline;

  # hl.bind("SUPER + Q", <dispatcher>)
  bind = keys: dispatcher: { _args = [ keys (lua dispatcher) ]; };

  # sway: Mod+h/j/k/l and Mod+arrows -> focus / Mod+Shift+... -> move
  focusDirs = [
    {
      keys = ["H" "left"];
      dir = "l";
    }
    {
      keys = ["J" "down"];
      dir = "d";
    }
    {
      keys = ["K" "up"];
      dir = "u";
    }
    {
      keys = ["L" "right"];
      dir = "r";
    }
  ];

  # sway: Mod+1..0 workspaces, Mod+Shift+1..0 move container to workspace
  # (sway maps key 0 to workspace number 10)
  workspaceBinds = builtins.concatMap (w: let
    id = if w == "0" then "10" else w;
  in [
    (bind "SUPER + ${w}" "hl.dsp.focus({ workspace = ${id} })")
    (bind "SUPER + SHIFT + ${w}" "hl.dsp.window.move({ workspace = ${id}, follow = true })")
  ]) [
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

  # Polkit authentication agent for both graphical sessions (hyprland and
  # sway): systemd user service bound to graphical-session.target.
  services.hyprpolkitagent.enable = true;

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
    # Hyprland 0.57 dropped hyprlang support: only hyprland.lua is read, and it
    # silently ignores a stray hyprland.conf.
    configType = "lua";
    package = pkgs.hyprland;
    portalPackage = pkgs.xdg-desktop-portal-hyprland;
    systemd = {
      enable = true;
      enableXdgAutostart = true;
      variables = ["--all"];
    };

    settings = {
      ####################################################################
      # Outputs / workspaces - identical geometry to programs/sway.nix
      # Hyprland rotates counter-clockwise for a given transform where sway
      # (wlroots) rotates clockwise, so sway's transform 270 (DP-1) is
      # hyprland's 1 and sway's 90 (HDMI-A-1) is hyprland's 3.
      ####################################################################
      monitor = [
        {
          output = "DP-1";
          mode = "2560x1440@59.95";
          position = "6400x680";
          scale = 1;
          transform = 1;
        }
        {
          output = "HDMI-A-1";
          mode = "2560x1440@59.95";
          position = "1120x680";
          scale = 1;
          transform = 3;
        }
        {
          output = "DP-2";
          mode = "3840x2160@144";
          position = "2560x1080";
          scale = 1;
        }
        {
          output = "DP-3";
          mode = "1920x1080@119.98";
          position = "3507x0";
          scale = 1;
        }
        # fallback for anything unconfigured
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
        }
      ];

      workspace_rule = [
        {
          workspace = "1";
          monitor = "HDMI-A-1";
        }
        {
          workspace = "2";
          monitor = "DP-2";
        }
        {
          workspace = "3";
          monitor = "DP-1";
        }
        {
          workspace = "4";
          monitor = "DP-3";
        }
      ];

      config = {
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
          shadow.enabled = false;
        };

        dwindle = {
          # behave more like sway/i3: keep the split direction of the parent
          preserve_split = true;
          force_split = 2;
        };

        misc = {
          disable_hyprland_logo = true;
          force_default_wallpaper = 0;
        };

        input = {
          # sway: type:pointer accel_profile flat, pointer_accel 0
          accel_profile = "flat";
          sensitivity = 0;
        };
      };

      ####################################################################
      # Keybinds - one-for-one with programs/sway.nix
      ####################################################################
      bind =
        [
          # sway: Mod+Return / Mod+d
          (bind "SUPER + Return" "hl.dsp.exec_cmd(${lib.generators.toLua {} terminal})")
          (bind "SUPER + D" "hl.dsp.exec_cmd(${lib.generators.toLua {} menu})")

          # sway: Mod+Shift+q
          (bind "SUPER + SHIFT + Q" "hl.dsp.window.close()")
        ]
        # sway: Mod+h/j/k/l and Mod+arrows -> focus
        ++ builtins.concatMap (d: map (k: bind "SUPER + ${k}" "hl.dsp.focus({ direction = \"${d.dir}\" })") d.keys) focusDirs
        # sway: Mod+Shift+h/j/k/l and Mod+Shift+arrows -> move
        ++ builtins.concatMap (d: map (k: bind "SUPER + SHIFT + ${k}" "hl.dsp.window.move({ direction = \"${d.dir}\" })") d.keys) focusDirs
        ++ [
          # sway: Mod+b splith, Mod+v splitv. Hyprland (dwindle) only has a
          # toggle, so both keys toggle the split direction.
          (bind "SUPER + B" "hl.dsp.layout(\"togglesplit\")")
          (bind "SUPER + V" "hl.dsp.layout(\"togglesplit\")")

          # sway: Mod+f fullscreen toggle
          (bind "SUPER + F" "hl.dsp.window.fullscreen({ action = \"toggle\", mode = \"fullscreen\" })")

          # sway: Mod+Shift+space floating toggle
          (bind "SUPER + SHIFT + space" "hl.dsp.window.float({ action = \"toggle\" })")

          # sway: Mod+w layout tabbed -> grouped (tabbed) windows
          (bind "SUPER + W" "hl.dsp.group.toggle()")

          # sway: Mod+r mode resize (see submaps below)
          (bind "SUPER + R" "hl.dsp.submap(\"resize\")")

          # sway: Mod+Shift+minus move scratchpad, Mod+minus scratchpad show
          (bind "SUPER + SHIFT + minus" "hl.dsp.window.move({ workspace = \"special:scratchpad\", follow = false })")
          (bind "SUPER + minus" "hl.dsp.workspace.toggle_special(\"scratchpad\")")

          # sway: Mod+Shift+c reload
          (bind "SUPER + SHIFT + C" "hl.dsp.reload_config()")

          # sway: Mod+Shift+e exec uwsm stop
          (bind "SUPER + SHIFT + E" "hl.dsp.exit()")

          # sway: Mod+Shift+s screenshot
          (bind "SUPER + SHIFT + S" "hl.dsp.exec_cmd(${lib.generators.toLua {} screenshot})")

          # sway: Mod+f11 / Mod+f12 nvidia power limit
          (bind "SUPER + F11" "hl.dsp.exec_cmd(\"lact power-limit set 150\")")
          (bind "SUPER + F12" "hl.dsp.exec_cmd(\"lact power-limit set 479\")")

          # sway: XF86 audio/media keys via swayosd-client
          (bind "XF86AudioRaiseVolume" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osd} --output-volume raise"})")
          (bind "XF86AudioLowerVolume" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osd} --output-volume lower"})")
          (bind "XF86AudioMute" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osd} --output-volume mute-toggle"})")
          (bind "XF86AudioMicMute" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osd} --input-volume mute-toggle"})")
          (bind "XF86AudioPlay" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osdPlayer} --playerctl play-pause"})")
          (bind "XF86AudioNext" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osdPlayer} --playerctl next"})")
          (bind "XF86AudioPrev" "hl.dsp.exec_cmd(${lib.generators.toLua {} "${osdPlayer} --playerctl prev"})")

          # sway: bindsym --whole-window BTN_EXTRA -> mute mic (mouse:275)
          (bind "mouse:275" "hl.dsp.exec_cmd(\"wpctl set-mute @DEFAULT_SOURCE@ toggle\")")

          # scroll through workspaces (sway has this on the bar/Mod+scroll too)
          (bind "SUPER + mouse_down" "hl.dsp.focus({ workspace = \"e+1\" })")
          (bind "SUPER + mouse_up" "hl.dsp.focus({ workspace = \"e-1\" })")
        ]
        ++ workspaceBinds;

      # sway: Mod+r -> resize mode
      define_submap = {
        _args = [
          "resize"
          (lua ''
            function()
              hl.bind("right", hl.dsp.window.resize({ x = 10, y = 0, relative = true }))
              hl.bind("left", hl.dsp.window.resize({ x = -10, y = 0, relative = true }))
              hl.bind("up", hl.dsp.window.resize({ x = 0, y = -10, relative = true }))
              hl.bind("down", hl.dsp.window.resize({ x = 0, y = 10, relative = true }))
              hl.bind("l", hl.dsp.window.resize({ x = 10, y = 0, relative = true }))
              hl.bind("h", hl.dsp.window.resize({ x = -10, y = 0, relative = true }))
              hl.bind("k", hl.dsp.window.resize({ x = 0, y = -10, relative = true }))
              hl.bind("j", hl.dsp.window.resize({ x = 0, y = 10, relative = true }))
              hl.bind("escape", hl.dsp.submap("reset"))
              hl.bind("Return", hl.dsp.submap("reset"))
            end
          '')
        ];
      };
    };
  };
}
