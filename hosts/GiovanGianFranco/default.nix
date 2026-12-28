{
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./boot.nix
    ./gpu.nix
    ./gpu-passthrough.nix
    ./audio.nix
    ./options.nix
    ./system-packages.nix
  ];

  # Work around regressions in the pinned nixpkgs-unstable revision.
  nixpkgs.overlays = [
    (_final: prev: {
      python314 = prev.python314.override {
        packageOverrides = pyFinal: pyPrev: {
          # flit-core 4 dropped the legacy [tool.flit.metadata] table still
          # used by vaa and deal (transitive dependencies of nix-alien).
          vaa = pyPrev.vaa.overridePythonAttrs (_: {
            nativeBuildInputs = [ pyFinal.flit-core_3 ];
          });
          deal = pyPrev.deal.overridePythonAttrs (_: {
            build-system = [ pyFinal.flit-core_3 ];
          });
          # Test snapshot is missing the `issuer` field added by the newer
          # OAuth client model; the package itself works.
          fastmcp = pyPrev.fastmcp.overridePythonAttrs (old: {
            disabledTests = (old.disabledTests or [ ]) ++ [ "test_storage_data_structure" ];
          });
        };
      };

      # devenv's pinned Nix fork needs libgit2 1.x, not the 2.0 default.
      devenv = prev.devenv.override {
        nixVersions = prev.nixVersions // {
          nixComponents_git = prev.nixVersions.nixComponents_git.overrideScope (
            _: _: {
              libgit2 = prev.libgit2;
            }
          );
        };
      };
    })
    inputs.nix-alien.overlays.default
  ];

  networking = {
    hostName = "GiovanGianFranco";
    networkmanager.enable = true;
  };

  hardware.bluetooth.enable = true;

  # HACK: https://github.com/NixOS/nixpkgs/issues/409986
  environment.etc."xdg/menus/applications.menu".source = pkgs.runCommand "applications.menu" { } ''
    cp ${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu $out
  '';

  # Needed by the libvirt guest account declared in modules/system/Vm.nix.
  users = {
    groups.gcis = { };
    users.gcis = {
      isSystemUser = true;
      group = "gcis";
    };

    users.andme.extraGroups = [
      "networkmanager"
      "libvirtd"
      "dialout"
      "kvm"
    ];
  };

  system.stateVersion = "25.11";
}
