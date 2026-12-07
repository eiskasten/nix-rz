{
  flake.homeModules.emacs = { pkgs, ... }: {
    services.emacs = {
      enable = true;
      client.enable = true;
      socketActivation.enable = true;
    };

    programs.emacs = {
      enable = true;
      package = pkgs.emacs-nox;
      extraPackages = epkgs: [
        epkgs.emms
        epkgs.magit
        epkgs.lsp-mode
      ];
    };
  };
}
