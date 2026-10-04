{ ... }:
{
  flake.homeModules.rofi =
    { pkgs, lib, ... }:
    {
      programs.rofi = {
        enable = true;

        plugins = [
        ];

        settings.modes = [
          "drun"
          "run"
          "combi"
          "window"
          "keys"

          "ssh"

          "filebrowser"
        ];
      };
    };
}
