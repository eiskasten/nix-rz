{
  self,
  inputs,
  ...
}:
{

  flake.overlays.libnfc-git = final: prev: {
    libnfc = prev.libnfc.overrideAttrs (old: {
      version = "git-${inputs.libnfc.shortRev or inputs.libnfc.dirtyShortRev or "unknown"}";

      src = inputs.libnfc;

      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
        final.autoreconfHook
        final.pkg-config
      ];
    });
  };

  flake.nixosModules.nfcModule =
    { pkgs, ... }:

    {
      # todo: find a replacement, does not compile anymore
      # hardware.nfc-nci.enable = true;

      # libnfc is fucked in the current version (1.8.0), it cannot initialize the device correctly
      nixpkgs.overlays = [
        self.overlays.libnfc-git
      ];

      environment.systemPackages = with pkgs; [
        libnfc
        mfoc-hardnested
      ];
    };
}
