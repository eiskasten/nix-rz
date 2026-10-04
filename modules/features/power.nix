{
  flake.nixosModules.powerModule = { lib, ... }: {
    services.power-profiles-daemon.enable = false;

    services.tlp = {
      enable = true;

      settings = {
        TLP_AUTO_SWITCH = 1;

        TLP_PROFILE_AC = "PRF";
        TLP_PROFILE_BAT = "SAV";

        CPU_ENERGY_PERF_POLICY_ON_PRF = "balance_performance";
        CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

        PLATFORM_PROFILE_ON_PRF = "performance";
        PLATFORM_PROFILE_ON_SAV = "low-power";
      };
    };

    # i don't want this by default, no reason to get annoyed by my fans all the time
    powerManagement.cpuFreqGovernor = lib.mkForce "powersave";
  };
}
