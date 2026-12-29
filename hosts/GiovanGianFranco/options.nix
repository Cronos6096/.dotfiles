{
  lib,
  ...
}:
with lib;
{
  moduli.system = {
    ai.enable = true;
    hyprland.enable = true;
    locale.enable = true;
    ly.enable = true;
    nvim.enable = true;
    services.enable = true;
    steam.enable = true;
    vm.enable = true;
    vr.enable = true;
  };
}
