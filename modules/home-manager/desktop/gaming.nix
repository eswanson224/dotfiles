{
  config,
  pkgs,
  ...
}:

let
  osuLazerVersion = "2026.1231.0-lazer";

  osuLazer = pkgs.osu-lazer-bin.overrideAttrs {
    version = osuLazerVersion;
    src = pkgs.fetchurl {
      url = "https://github.com/ppy/osu/releases/download/${osuLazerVersion}/osu.AppImage";
      hash = "sha256-EB1/zxVEW+QDMAZkyeWyfSmFga0vTNkjmZRFNjc04No=";
    };
  };

  osuLauncher = pkgs.writeShellApplication {
    name = "osu!";
    runtimeInputs = [ pkgs.gamemode ];
    text = ''
      export SDL_VIDEODRIVER="''${SDL_VIDEODRIVER:-wayland}"
      export OSU_TEMP_TESTING_BASS_CONFIG_DEV_PERIOD="''${OSU_TEMP_TESTING_BASS_CONFIG_DEV_PERIOD:--128}"
      export OSU_EXTERNAL_UPDATE_PROVIDER=1

      # Register this PID with gamemoded before exec so GameMode stays active
      # for the whole osu! session without LD_PRELOAD crossing the AppImage FHS.
      gamemoded -r"$$" >/dev/null 2>&1 || true

      exec "${osuLazer}/bin/osu!" "$@"
    '';
  };

  osuLazerWrapped = pkgs.symlinkJoin {
    name = "osu-lazer-${osuLazer.version}";
    paths = [ osuLazer ];
    postBuild = ''
      rm -rf "$out/bin"
      mkdir -p "$out/bin"
      ln -s "${osuLauncher}/bin/osu!" "$out/bin/osu!"
    '';
    inherit (osuLazer) meta;
  };
in
{
  home.packages = with pkgs; [
    r2modman
    osuLazerWrapped
  ];

  catppuccin.mangohud.enable = false;
  programs.mangohud = {
    enable = true;

    settings = {
      # Frame performance
      fps = true;
      frametime = true;
      frame_timing = true;

      # CPU
      cpu_stats = true;
      core_load = true;
      cpu_temp = true;
      cpu_mhz = true;
      cpu_power = true;

      # GPU
      gpu_stats = true;
      gpu_temp = true;
      gpu_core_clock = true;
      gpu_power = true;

      # Memory
      ram = true;
      vram = true;
      procmem = true;

      # Hardware issues
      throttling_status = true;

      # Benchmark logging
      output_folder = "${config.home.homeDirectory}/mangohud-logs";
      log_interval = 100;

      benchmark_percentiles = [
        97
        "AVG"
        1
        "0.1"
      ];

      toggle_logging = "Shift_L+F2";
    };
  };

  programs.lutris = {
    enable = true;
    protonPackages = [ pkgs.proton-ge-bin ];
    winePackages = [ pkgs.wineWow64Packages.stable ];
  };
}
