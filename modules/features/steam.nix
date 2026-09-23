{
  flake.nixosModules.steamModule = {
    programs.steam = {
      enable = true;
    };
  };
}
