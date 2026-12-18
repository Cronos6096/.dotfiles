{
  pkgs,
  inputs,
  lib,
  config,
  ...
}:
with lib;
let
  shellAliases = {
    ls = "eza";
    ff = "fastfetch";
    rebuild = "nh os switch ~/.dotfiles/ -H GiovanGianFranco --update";
    rb = "rebuild";
    rbsrv = "nixos-rebuild switch --flake ~/.dotfiles/#server --build-host root@192.168.1.167 --target-host root@192.168.1.167 --sudo --use-substitutes";
    rbc = "rebuild && clean";
    rebuildnoup = "nh os switch ~/.dotfiles/ -H GiovanGianFranco";
    clean = "nh clean all";
    cdconf = "z ~/.dotfiles";
    v = "nvim";
    py = "python";
    ns = "nix-search-tv print | fzf --preview 'nix-search-tv preview {}' --scheme history";
    zj = "zellij";
    ssh = "kitten ssh";
    cat = "bat";
    cd = "z";
    tree = "eza --git --icons --tree";
    dnd = "kitten dnd";
    looking-glass = "looking-glass-client -m 99 -F";
  };
in
{
  config = mkIf config.moduli.home-manager.terminal.enable {
    programs = {
      # Nh
      nh = {
        enable = true;
        clean.enable = true;
        clean.extraArgs = "--keep-since 1d --keep 3";
        flake = "/home/andme/.dotfiles/";
      };

      fish = {
        enable = true;
        inherit shellAliases;
        interactiveShellInit = ''
          set fish_greeting
          ${pkgs.any-nix-shell}/bin/any-nix-shell fish --info-right | source
        '';
        functions = {
          # Attaching to a serialized session resurrects its panes suspended by
          # default. Force-run them so all commands resume immediately.
          zellij = ''
            if test (count $argv) -ge 1; and contains -- $argv[1] attach a
                if not contains -- --force-run-commands $argv; and not contains -- -f $argv
                    set argv $argv[1] --force-run-commands $argv[2..]
                end
            end
            command zellij $argv
          '';
        };
      };

      zoxide = {
        enable = true;
        enableFishIntegration = true;
      };

      starship = {
        enableFishIntegration = true;
        enable = true;
      };

      nix-search-tv = {
        enable = true;
      };

      zellij = {
        enable = true;
        settings = {
          on_quit = "quit";
          simplified_ui = true;
          attach_to_session = true;
          serialize_pane_viewport = true;
          scrollback_lines_to_serialize = 10000;
          session_serialization = true;
          serialization_interval = 30;
          focus_follows_mouse = true;
          mouse_click_through = true;
          attention = {
            track_commands = true;
          };
          show_startup_tips = false;
        };
      };
    };

    programs.nix-index-database.comma.enable = true;
    programs.nix-index.enable = true;

    home.packages = with pkgs; [
      any-nix-shell
      fzf
      git
      ncdu
      dysk
      tealdeer
      wget
      ripgrep
      which
      bat
      eza
      fd
      inputs.nix-alien.packages.${pkgs.system}.default
      devenv

      unp
      unrar
      unzip
      xz
      zip
    ];
  };
}
