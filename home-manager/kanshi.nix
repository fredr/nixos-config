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
              # No mode: sway sets it, see the output config in sway/default.nix.
              # A rate the monitor isn't offering would fail the whole profile
              # here, and what it offers through the dock varies.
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
