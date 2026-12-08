{
  self,
  inputs,
  ...
}:
let
  vimSettings = pkgs: {
    keymaps = [
      {
        key = "<S-l>";
        mode = "n";
        action = "<cmd>BufferLineCycleNext<CR>";
        desc = "Next buffer";
      }
      {
        key = "<S-h>";
        mode = "n";
        action = "<cmd>BufferLineCyclePrev<CR>";
        desc = "Previous buffer";
      }
      {
        key = "<leader>bd";
        mode = "n";
        action = "<cmd>bdelete<CR>";
        desc = "Delete buffer";
      }
    ];
    autocmds = [
      {
        event = [ "FileType" ];
        pattern = [
          "json"
          "jsonc"
        ];
        command = "setlocal tabstop=2 shiftwidth=2 softtabstop=2 expandtab";
        desc = "Use 2-space indent for JSON";
      }
    ];

    # Fix for pressing <CR> twice in foot
    luaConfigRC.disableKittyKeyboardProtocol = ''
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
          io.stdout:write("\027[>1u")
        end,
      })

      vim.api.nvim_create_autocmd("VimLeavePre", {
        callback = function()
          io.stdout:write("\027[<1u")
        end,
      })
    '';

    luaConfigRC.typstPreview = ''
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "typst",
        callback = function(ev)
          vim.keymap.set("n", "<leader>tp", function()
            local file = vim.fn.expand("%")
            local pdf = vim.fn.expand("%:r") .. ".pdf"

            vim.fn.jobstart({ "typst", "watch", file }, { detach = true })
            vim.fn.jobstart({ "xdg-open", pdf }, { detach = true })
          end, { buffer = ev.buf, desc = "Typst preview" })
        end,
      })
    '';

    # Enable wayland clipboard
    clipboard = {
      enable = true;
      providers.wl-copy.enable = true;
      registers = "unnamedplus";
    };
    # Enable custom theming options
    # theme.enable = true;
    # theme.transparent = true;
    # theme.name = "dracula";
    # theme.style = "dark";

    # Enable Treesitter
    treesitter.enable = true;
    treesitter.context.enable = true;
    treesitter.indent.enable = false;
    autocomplete.nvim-cmp.enable = true;
    comments.comment-nvim.enable = true;

    telescope = {
      enable = true;
    };

    extraPlugins.nvim-lilypond-suite = {
      package = pkgs.vimUtils.buildVimPlugin {
        pname = "nvim-lilypond-suite";
        version = "unstable";

        src = pkgs.fetchFromGitHub {
          owner = "martineausimon";
          repo = "nvim-lilypond-suite";
          rev = "master";
          hash = "sha256-zrm2ThlFVAknmNx7BLFS3XQiU5wAxBs97RwhbhG7xek=";
        };

        nvimRequireCheck = false;
        doCheck = false;
      };

      setup = ''
        require("nvls").setup({
          lilypond = {
            mappings = {
              player = "<F3>",
              compile = "<F5>",
              open_pdf = "<F6>",
            },
          },
        })
      '';
    };

    # Other options will go here. Refer to the config
    # reference in Appendix B of the nvf manual.
    # ...

    filetree = {
      neo-tree = {
        enable = true;
      };
    };

    tabline.nvimBufferline = {
      enable = true;

      setupOpts.options = {
        mode = "buffers";
        diagnostics = "nvim_lsp";
        always_show_bufferline = true;
      };
    };

    git = {
      enable = true;
      git-conflict = {
        enable = true;
      };
      gitsigns = {
        enable = true;
        setupOpts = {
          current_line_blame = true;
          current_line_blame_opts = {
            delay = 0;
          };
        };
      };
    };

    languages = {
      enableTreesitter = true;
      rust = {
        enable = true;
        format.enable = true;
        lsp.enable = true;
        treesitter.enable = true;
        extensions.crates-nvim.enable = true;
      };
      go = {
        enable = true;
      };
      elixir = {
        enable = true;

        elixir-tools.enable = true;
        format.enable = true;
      };

      nix = {
        enable = true;

        lsp = {
          enable = true;
          servers = [ "nixd" ];
        };
      };
      python = {
        enable = true;
      };
      lua = {
        enable = true;
      };

      markdown = {
        enable = true;
        extensions = {
          markview-nvim = {
            enable = true;
            setupOpts = {
              preview = {
                filetypes = [
                  "markdown"
                  "quarto"
                  "rmd"
                ];
              };
            };
          };
        };
        format = {
          enable = true;
          type = [ "prettier" ];
        };
      };
      html = {
        enable = true;
      };
      css = {
        enable = true;
      };
      typst = {
        enable = true;
      };
      terraform = {
        enable = true;
        format = {
          enable = true;
        };
      };
      yaml.enable = true;
      json = {
        enable = true;
        lsp.enable = true;
        lsp.servers = [ "vscode-json-language-server" ];
      };
    };

    lsp = {
      enable = true;
      formatOnSave = true;
      inlayHints.enable = true;
      lspSignature.enable = true;
      trouble.enable = true;

      servers = {
        nixd = {
          enable = true;

          settings = {
            nixd = {
              nixpkgs.expr = "import ${inputs.nixpkgs} { }";

              formatting.command = [ "${pkgs.nixfmt}/bin/nixfmt" ];
              options = {
                nixos.expr = ''
                  (import ${inputs.nixpkgs}/nixos {
                    configuration = {};
                  }).options
                '';
              };
            };
          };
        };

        vscode-json-language-server = {
          enable = true;

          settings = {
            json = {
              format = {
                enable = true;
                tabSize = 2; # ← change from 8
                insertSpaces = true;
              };
            };
          };
        };
      };
    };

    diagnostics = {
      enable = true;
      config = {
        virtual_text = true;
        signs = true;
        underline = true;
        update_in_insert = false;
      };
    };

    debugger.nvim-dap.enable = true;

    spellcheck = {
      enable = true;
      languages = [
        "en"
        "de"
      ];
    };

    notes.obsidian.enable = false;
  };
  nvfConfig =
    pkgs:
    inputs.nvf.lib.neovimConfiguration {
      inherit pkgs;
      modules = [
        {
          config.vim = vimSettings pkgs // {
            theme.enable = true;
            theme.transparent = true;
            theme.name = "dracula";
            theme.style = "dark";
          };
        }
      ];
    };
in
{
  flake.nixosModules.nvModule =
    { pkgs, ... }:
    {
      imports = [
        inputs.nvf.nixosModules.default
      ];

      programs.nvf = {
        enable = true;
        enableManpages = true;
        settings.vim = vimSettings pkgs;
      };
    };

  flake.homeModules.nvModule =
    { pkgs, ... }:
    {
      imports = [
        inputs.nvf.homeManagerModules.default
      ];

      programs.nvf = {
        enable = true;
        enableManpages = true;
        settings.vim = vimSettings pkgs;
      };
    };

  perSystem =
    { pkgs, ... }:
    let
      nv = nvfConfig pkgs;
    in
    {
      apps.nv = {
        type = "app";
        program = "${nv.neovim}/bin/nvim";
      };

      packages.nvim = nv.neovim;
    };
}
