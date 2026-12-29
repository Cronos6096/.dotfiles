{
  lib,
  ...
}:
with lib;
{
  options.moduli.system = {
    ai.enable = mkEnableOption "AI tooling (LM Studio)";
    hyprland.enable = mkEnableOption "Hyprland compositor";
    locale.enable = mkEnableOption "Locale and keyboard layout";
    ly.enable = mkEnableOption "Ly display manager";
    nvim.enable = mkEnableOption "Neovim (nvf)";
    services.enable = mkEnableOption "Desktop integration services";
    steam.enable = mkEnableOption "Steam";
    vm.enable = mkEnableOption "Virtual machines";
    vr.enable = mkEnableOption "VR";
  };
}
