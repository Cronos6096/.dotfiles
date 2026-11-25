{
  pkgs,
  lib,
  config,
  ...
}:
with lib;
let
  dotfiles = "${config.home.homeDirectory}/.dotfiles/modules/home-manager/hyprland";
in
{
  config = mkIf config.moduli.home-manager.hyprland.enable {
    wayland.windowManager.hyprland = {
      enable = true;
      configType = "hyprlang";
    };

    home = {
      file = {
        ".config/hypr/autostart.lua".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/autostart.lua"
        );
        ".config/hypr/env.lua".source = mkForce (config.lib.file.mkOutOfStoreSymlink "${dotfiles}/env.lua");
        ".config/hypr/hyprland.lua".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/hyprland.lua"
        );
        ".config/hypr/looks.lua".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/looks.lua"
        );
        ".config/hypr/keybinds.lua".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/keybinds.lua"
        );
        ".config/hypr/monitors.lua".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/monitors.lua"
        );
        ".config/pypr/config.toml".source = mkForce (
          config.lib.file.mkOutOfStoreSymlink "${dotfiles}/pyprland.toml"
        );
      };

      packages = with pkgs; [
        awww
        bibata-cursors
        brightnessctl
        clipse
        hyprmon
        hyprpolkitagent
        hyprshot
        hyprshutdown
        hyprsome
        jq
        kdePackages.kdeconnect-kde # kdeconnectd
        networkmanager
        pyprland
        udiskie
        vicinae
        wireplumber # wpctl
        wl-clipboard
      ];
    };
  };
}
