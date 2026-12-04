let
  musicDirectory = "/storage/music";
in
{
  services = {
    mpd = {
      enable = true;
      inherit musicDirectory;
      playlistDirectory = "/storage/music/playlists";
      dbFile = null; # Must be null when using remote database / stellite mode
      network = {
        startWhenNeeded = false;
        listenAddress = "/tmp/mpd_socket";
      };
      extraConfig = ''
        auto_update "yes"
        auto_update_depth "5"
        database {
          plugin "proxy"
          host "192.168.0.201"
          port "6600"
        }
        audio_output {
          type "pipewire"
          name "PipeWire Sound Server"
        }
        audio_output {
          type "fifo"
          name "Visualizer feed"
          path "/tmp/mpd.fifo"
          format "44100:24:2"
        }
        replaygain  "auto"
        filesystem_charset "UTF-8"
      '';
    };

    mpd-discord-rpc = {
      enable = true;
      settings = {
        hosts = [
          "/tmp/mpd_socket"
        ];
      };
    };
    mpdris2 = {
      enable = true;
      settings = {
        Connection = {
          host = "/tmp/mpd_socket";
        };
        Library = {
          music_dir = musicDirectory;
        };
      };
    };
  };
}
