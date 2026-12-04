{
  programs.rofi = {
    enable = true;
    #            font = "JetBrainsMono Nerd Font 18";
    settings = {
      run-command = "uwsm app -- {cmd}";
      modes = [
        "drun"
        "window"
        "run"
      ];
    };
  };
}
