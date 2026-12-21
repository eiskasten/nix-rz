{
  flake.homeModules.emacs = { pkgs, ... }: {
    services.emacs = {
      enable = true;
      client.enable = true;
      socketActivation.enable = true;
    };

    home.packages = with pkgs; [
      nixd
      nixfmt
      pyright
      rust-analyzer
    ];

    programs.emacs = {
      enable = true;
      package = pkgs.emacs;
      extraPackages = epkgs: [
        epkgs.emms
        epkgs.magit
        epkgs.lsp-mode

        epkgs.company
        epkgs.nix-mode
        epkgs.rust-mode
      ];
      extraConfig = ''
        (require 'lsp-mode)
        (require 'company)

        (setq-default display-line-numbers-type 'relative)
        (global-display-line-numbers-mode 1)


        (setq lsp-keymap-prefix "C-c l")
        (setq lsp-nix-nixd-server-path "nixd")
        (setq lsp-nix-nil-server-path nil)

        (add-hook 'nix-mode-hook #'lsp-deferred)
        (add-hook 'python-mode-hook #'lsp-deferred)
        (add-hook 'rust-mode-hook #'lsp-deferred)

        (add-hook 'after-init-hook #'global-company-mode)

        (setq company-idle-delay 0.2)
        (setq company-minimum-prefix-length 1)
      '';
    };
  };
}
