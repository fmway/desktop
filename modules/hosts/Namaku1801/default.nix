{ fmx, den, lib, inputs, ... }: let
  inherit (den.lib.aspects) fx;
in {
  # den.aspects.fmway.excludes = [
  #   <fmx/desktops/shells/noctalia>
  # ];
  den.aspects.fmway.provides.Namaku1801 = {
  #   # replace noctalia to dms
  #   # meta.handleWith = den.lib.aspects.fx.constraints.substitute <fmx/desktops/shells/noctalia> <fmx/desktops/shells/dms>;
  #   excludes = [
  #     <fmx/desktops/shells/noctalia>
  #   ];
  #   includes = [
  #     <fmx/desktops/shells/dms>
  #   ];
  };
  den.hosts.x86_64-linux.Namaku1801 = {
    hardware = "lenovo-thinkpad-t480";
    persistent.enable = true;
    persistent.cacheDirectory = "/persist/shared_cache";
    persistent.rollbackCommands = ''
      zfs rollback -r zroot/ROOT@blank
    '';
    scx = {
      default.scheduler = "scx_bpfland";
      default.args = [ "-f" "-k" "-p" ];

      alter.scheduler = "scx_flash";
      alter.args = [ "-k" ];
    };

    zram.size = 16384; # 16GB
    zram.priority = 100;

    battery_limit = 10; # autoshutdown when battery under 10%

    timeZone = "Asia/Jakarta";
    locale = "en_US.UTF-8";
    extraLocale = "id_ID.UTF-8";
    configurationLimit = 20;
  };
  den.aspects.Namaku1801 = {
    includes = [
      <fmx/essentials/openssh/allow-users>
      <fmx/display-managers/ly>
      <fmx/privileges/_>
      <fmx/tools/nix-ld>
      <fmx/tools/keymapper/keyd>
      <fmx/editors/nixvim>
      <fmx/file-managers/yazi>
      <fmx/disk/zfs>
      <fmx/disk/zfs/auto-snapshot>
      <fmx/kernels/cachy>
      (fmx.disk._.zfs._.auto-scrub "weekly")
    ];
    # provides.to-users.meta.handleWith = [
    #   (fx.constraints.substitute <fmx/nix/runtime/nix> <fmx/nix/runtime/dnix>)
    # ];
    provides.to-users.nixos = { config, pkgs, ... }:
    {
      nixpkgs.overlays = [
        (self: super: {
          libinput =
            if (lib.versions.compareVersions super.libinput.version "1.33.0" > 0) then
              super.libinput
            else
              super.libinput.overrideAttrs (o: rec {
                version = "1.33.1";
                src = self.fetchFromGitLab {
                  domain = "gitlab.freedesktop.org";
                  owner = "libinput";
                  repo = "libinput";
                  tag = version;
                  hash = "sha256-LwAxnx+/nnWavsEXnmYxHkxHukm/wvupmS5enK2ShaA=";
                };
              });
        })
        (self: super: import ../../../packages { inherit lib; pkgs = super; })
        (self: super: {
          niri = super.niri.overrideAttrs (o: {
            src = <sources/niri>;
            patches = o.patches or [] ++ [
              ../../../patches/niri/cursor-zoom.patch
            ];
            cargoHash = "sha256-/ZgyI0qVnU6BwN8sSychs7Asuj3gg/KqETu2bqFKZLc=";
          });
        })
      ];
      environment.systemPackages = with pkgs; [
        qr-watcher
        watch-clip-sync
      ];
      programs.fish.useBabelfish = true;

      imports = [
        inputs.nixvim.nixosModules.nixvim
      ];
      programs.nixvim.enable = true;
      programs.nixvim.imports = [
        # nixvimModule
      ];

      # disable capslock
      services.xserver.xkb.options = lib.mkAfter "grp:shifts_toggle";

      services.xserver.xkb.layout = "us";
      console.keyMap = "us";
      networking.hostId = lib.mkDefault "4970ef8d"; # required for zfs

      boot.kernelModules = [ "kvm-intel" ];

      services.zfs.autoSnapshot = {
        enable = true;
        frequent = 0;
        hourly = 0;
        daily = 0;
        weekly = 2;
        monthly = 1;
      };

      services.zfs.autoScrub.interval = "weekly";
    };
    provides.to-users.includes = [
      { homeManager.imports = [ inputs.fmway-modules.homeManagerModules.fish-keybindings ]; }
      <fmx/tools/ai>
      <fmx/essentials>
      <fmx/nix/proxy>
      <fmx/shells/fish>
      <fmx/shells/nushell>
      # <fmx/containers/waydroid>
      <fmx/containers/flatpak>
      <fmx/containers/docker>
      # <fmx/containers/bottles>
      # (fmx.nix._.gc "--delete-older-than 3d" "Mon,Fri *-*-* 00:00:00")
    ];

    provides.to-users.homeManager =
    { config, ... }:
    {
      home = {
        sessionPath = map (x: "${config.home.homeDirectory}/${x}/bin") [
          ".local"
          ".bun"
        ];

        sessionVariables = rec {
          ASSETS = "${config.home.homeDirectory}/assets";
          ASET = "${config.home.homeDirectory}/aset";
          GITHUB = "${ASET}/Github";
          DOWNLOADS = "${config.home.homeDirectory}/Downloads";
        };

        # disable capslock
        keyboard.options = [
          "grp:shifts_toggle"
        ];
      };
    };
  };

  source-archives.niri = "https://github.com/niri-wm/niri/archive/main.tar.gz";
}
