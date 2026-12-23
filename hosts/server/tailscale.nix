{ ... }:
{
  services.tailscale = {
    enable = true;
    openFirewall = true;
    useRoutingFeatures = "server";
    extraSetFlags = [
      "--ssh"
      "--advertise-routes=192.168.1.0/24"
    ];
  };

  # Allow tailnet clients to reach services on this host and route through to the LAN.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
}
