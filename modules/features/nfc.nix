{ ... }:
{
  flake.nixosModules.nfcModule =
    { pkgs, ... }:
    {
      # todo: find a replacement, does not compile anymore
      # hardware.nfc-nci.enable = true;

      environment.systemPackages = with pkgs; [
        libnfc
      ];
    };
}
