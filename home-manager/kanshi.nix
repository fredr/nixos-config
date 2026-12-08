{ pkgs, ... }:
let
  # Outputs are destroyed and re-created across suspend/resume, which leaves
  # waybar's sway/workspaces module empty (Alexays/Waybar#3163). kanshi
  # re-applies a profile once the outputs have settled, so that is the right
  # moment to rebuild the bar.
  restartWaybar = "${pkgs.systemd}/bin/systemctl --user restart waybar.service";
in
{
  services.kanshi = {
    enable = true;

    settings = [
      {
        profile = {
          name = "none";

          exec = [ restartWaybar ];

          outputs = [
            {
              criteria = "eDP-1";
              position = "0,0";
              mode = "1920x1200@60.001Hz";
              status = "enable";
            }
          ];
        };
      }
      {
        profile = {
          name = "home";

          exec = [ restartWaybar ];

          outputs = [
            {
              criteria = "eDP-1";
              position = "740,1440";
              mode = "1920x1200@60.001Hz";
              status = "enable";
            }
            {
              # Any serial, there is one of these at more than one desk
              criteria = "ASUSTek COMPUTER INC VG34VQL3A *";
              position = "0,0";
              # No refresh rate, so kanshi picks the highest available: 165 Hz
              # over DisplayPort through the dock, 100 Hz over HDMI. A fixed
              # rate would fail the whole profile on the connection lacking it.
              mode = "3440x1440";
              status = "enable";
            }
          ];
        };
      }
      {
        profile = {
          name = "aoc";

          exec = [ restartWaybar ];

          outputs = [
            {
              criteria = "eDP-1";
              position = "0,1080";
              mode = "1920x1200@60.001Hz";
              status = "enable";
            }
            {
              criteria = "AOC 2790 AMTK39A000860";
              position = "0,0";
              mode = "1920x1080@60Hz";
              status = "enable";
            }
          ];
        };
      }
    ];
  };
}
