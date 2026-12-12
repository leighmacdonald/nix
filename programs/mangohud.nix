{
  # MangoHud overlay. Enabled per command (`mangohud %command%` in Steam launch
  # options, or `mangohud <app>`); it is deliberately not injected session-wide,
  # so the desktop is untouched. Toggle in-game with Shift_R+F12.
  # Colors, font size and background alpha come from stylix
  # (see the mangohud target), so only layout/metrics are set here.
  programs.mangohud = {
    enable = true;
    #enableSessionWide = true;
    settings = {
      fps = true;
      frame_timing = true;
      cpu_stats = true;
      gpu_stats = true;
      cpu_temp = true;
      gpu_temp = true;
      ram = true;
      vram = true;
      gpu_name = true;
      vulkan_driver = true;
      position = "top-left";
      toggle_hud = "Shift_R+F12";
    };
  };
}
