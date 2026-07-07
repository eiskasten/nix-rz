{ ... }: {
  flake.homeModules.protonmailBridge =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      cfg = config.richard.protonmailBridge;

      accountType = lib.types.submodule (
        { name, ... }: {
          options = {
            enable = lib.mkEnableOption "Proton Bridge account";

            allMailVisibility = lib.mkOption {
              type = lib.types.enum [
                "hide"
                "show"
              ];
              default = "hide";
              description = "Choose not to list the 'All Mail' folder in your local client.";
            };

            badEvent = lib.mkOption {
              type = lib.types.enum [
                "logout"
                "synchronize"
              ];
              default = "synchronize";
              description = "Manage actions when bad event error occurs.";
            };

            cert = lib.mkOption {
              type = lib.types.nullOr lib.types.path;
              default = null;
              description = "Import a TLS certificate to be used by Bridge.";
            };

            proxy = lib.mkOption {
              type = lib.types.enum [
                "allow"
                "disallow"
              ];
              default = "disallow";
              description = "Allow or disallow bridge to securely connect to proton via a third party when it is being blocked.";
            };

            address = lib.mkOption {
              type = lib.types.str;
              default = name;
            };

            userName = lib.mkOption {
              type = lib.types.str;
              default = name;
            };

            realName = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
            };

            passwordFile = lib.mkOption {
              type = lib.types.path;
              default = "${config.xdg.configHome}/protonmail-bridge/accounts/${name}/password";
            };

            login = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = false;
              };

              passwordFile = lib.mkOption {
                type = lib.types.nullOr lib.types.path;
                default = null;
                description = "File containing the Proton account password.";
              };

              mailboxPasswordFile = lib.mkOption {
                type = lib.types.nullOr lib.types.path;
                default = null;
                description = "Optional legacy Proton mailbox password.";
              };
            };

            primary = lib.mkOption {
              type = lib.types.bool;
              default = false;
            };

            server = {
              imapPort = lib.mkOption {
                type = lib.types.port;
                default = 1143;
                description = "Port number of IMAP server.";
              };

              smtpPort = lib.mkOption {
                type = lib.types.port;
                default = 1025;
                description = "Port number of SMTP server.";
              };
            };
          };
        }
      );

      enabledAccounts = lib.filterAttrs (_: a: a.enable) cfg.accounts;

      accountNames = lib.attrNames enabledAccounts;

      configureScript = pkgs.writeShellApplication {
        name = "protonmail-bridge-configure";

        runtimeInputs = [
          cfg.package
          pkgs.coreutils
          pkgs.gawk
          pkgs.gnugrep
          pkgs.gnused
        ];

        text = ''
          set -eu

          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/protonmail-bridge-hm"
          mkdir -p "$state_dir"

          # This is intentionally best-effort. The Bridge CLI is not a stable API.
          # The point is: systemd owns the imperative reconciliation step.
          {
            printf '%s\n' 'settings'
            printf '%s\n' 'info'
            printf '%s\n' 'quit'
          } | protonmail-bridge -c > "$state_dir/configure.log" 2>&1 || {
            cat "$state_dir/configure.log" >&2
            exit 1
          }
        '';
      };

      loginScript = pkgs.writeShellApplication {
        name = "protonmail-bridge-login";

        runtimeInputs = [
          cfg.package
          pkgs.coreutils
        ];

        text = ''
          set -eu

          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (_name: account: ''
              email="${account.address}"
              password="$(cat "${account.login.passwordFile}")"

              {
                printf '%s\n' 'login'
                printf '%s\n' "$email"
                printf '%s\n' "$password"
                ${lib.optionalString (account.login.mailboxPasswordFile != null) ''
                  printf '%s\n' "$(cat "${account.login.mailboxPasswordFile}")"
                ''}
                printf '%s\n' 'quit'
              } | protonmail-bridge -c
            '') enabledAccounts
          )}
        '';
      };

      exportPasswordsScript = pkgs.writeShellApplication {
        name = "protonmail-bridge-export-passwords";

        runtimeInputs = [
          cfg.package
          pkgs.coreutils
          pkgs.gawk
          pkgs.gnugrep
          pkgs.gnused
          pkgs.pass
        ];

        text = ''
          set -eu

          state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/protonmail-bridge-hm"
          mkdir -p "$state_dir"

          info_file="$state_dir/info.log"

          {
            printf '%s\n' 'info'
            printf '%s\n' 'quit'
          } | protonmail-bridge -c > "$info_file" 2>&1 || {
            cat "$info_file" >&2
            exit 1
          }

          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (name: account: ''
              password="$(
                awk '
                  BEGIN { found = 0 }
                  /${account.address}/ { found = 1 }
                  found && /Password/ {
                    sub(/^.*Password:[[:space:]]*/, "")
                    print
                    exit
                  }
                ' "$info_file"
              )"

              if [ -z "$password" ]; then
                echo "Could not extract Bridge password for ${account.address}" >&2
                echo "Inspect: $info_file" >&2
                exit 1
              fi

              ${lib.optionalString (cfg.passwordStore.backend == "file" || cfg.passwordStore.backend == "both") ''
                out="${account.passwordFile}"
                mkdir -p "$(dirname "$out")"
                umask 077
                printf '%s\n' "$password" > "$out"
                chmod 600 "$out"
              ''}

              ${lib.optionalString (cfg.passwordStore.backend == "pass" || cfg.passwordStore.backend == "both") ''
                pass_name="${cfg.passwordStore.passPrefix}/${account.address}"
                printf '%s\n' "$password" | pass insert -m -f "$pass_name"
              ''}
            '') enabledAccounts
          )}
        '';
      };
    in
    {
      options.richard.protonmailBridge = {
        enable = lib.mkEnableOption "Proton Mail Bridge";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.protonmail-bridge;
        };

        accounts = lib.mkOption {
          type = lib.types.attrsOf accountType;
          default = { };
        };

        imap = {
          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 1143;
          };
        };

        smtp = {
          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 1025;
          };
        };

        passwordStore = {
          backend = lib.mkOption {
            type = lib.types.enum [
              "file"
              "pass"
              "both"
            ];
            default = "file";
          };

          passPrefix = lib.mkOption {
            type = lib.types.str;
            default = "mail/protonmail-bridge";
          };
        };
      };

      config = lib.mkIf cfg.enable {
        services.protonmail-bridge = {
          enable = true;
          package = cfg.package;
        };

        accounts.email.accounts = lib.mapAttrs (_: account: {
          inherit (account)
            address
            userName
            passwordFile
            primary
            ;

          realName = lib.mkIf (account.realName != null) account.realName;

          imap = {
            host = cfg.imap.host;
            port = cfg.imap.port;
            tls = {
              enable = true;
              useStartTls = true;
            };
          };

          smtp = {
            host = cfg.smtp.host;
            port = cfg.smtp.port;
            tls = {
              enable = true;
              useStartTls = true;
            };
          };

          flavor = "plain";
        }) enabledAccounts;

        systemd.user.services.protonmail-bridge-configure = {
          Unit = {
            Description = "Configure Proton Mail Bridge via CLI";
            After = [ "protonmail-bridge.service" ];
            Wants = [ "protonmail-bridge.service" ];
          };

          Service = {
            Type = "oneshot";
            ExecStart = "${configureScript}/bin/protonmail-bridge-configure";
          };

          Install = {
            WantedBy = [ "default.target" ];
          };
        };

        systemd.user.services.protonmail-bridge-login = {
          Unit = {
            Description = "Login Proton Mail Bridge account via CLI";
            After = [ "protonmail-bridge.service" ];
            Wants = [ "protonmail-bridge.service" ];
          };

          Service = {
            Type = "oneshot";
            ExecStart = "${loginScript}/bin/protonmail-bridge-login";
          };
        };

        systemd.user.services.protonmail-bridge-export-passwords = {
          Unit = {
            Description = "Export Proton Mail Bridge passwords for accounts.email";
            After = [
              "protonmail-bridge.service"
              "protonmail-bridge-configure.service"
            ];
            Wants = [ "protonmail-bridge.service" ];
          };

          Service = {
            Type = "oneshot";
            ExecStart = "${exportPasswordsScript}/bin/protonmail-bridge-export-passwords";
          };

          Install = {
            WantedBy = [ "default.target" ];
          };
        };
      };
    };
}
