{ config, ... }:
{
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
  };

  services.fail2ban = {
    enable = true;
    bantime-increment.enable = true;
  };

  users.users.andme.extraGroups = [ "docker" ];

  networking.hosts."127.0.0.1" = [ "homeassistant.casindra.duckdns.org" ];

  virtualisation.oci-containers = {
    backend = "docker";
    containers = {
      home-assistant = {
        image = "ghcr.io/home-assistant/home-assistant:stable@sha256:03c0f60f78b6957be16883a996aca11ba3b8bb9cdde4110e6f926a85cdcb2c6d";
        autoStart = true;

        environment = {
          TZ = "Europe/Rome";
        };

        volumes = [
          "/var/lib/home-assistant:/config"
        ];

        extraOptions = [
          "--network=host"
          "--cap-add=NET_ADMIN"
          "--cap-add=NET_RAW"
          "--cap-add=SYS_ADMIN"
        ];
      };
    };
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "and.merciaro@gmail.com";
  };

  services = {
    nginx = {
      enable = true;
      recommendedProxySettings = true;
      recommendedTlsSettings = true;
      recommendedGzipSettings = true;
      recommendedOptimisation = true;

      virtualHosts = {
        "_" = {
          default = true;
          rejectSSL = true;
          listen = [
            {
              addr = "0.0.0.0";
              port = 443;
              ssl = true;
            }
            {
              addr = "[::]";
              port = 443;
              ssl = true;
            }
          ];
        };

        "homeassistant.casindra.duckdns.org" = {
          useACMEHost = "casindra.duckdns.org";
          onlySSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:8123";
            proxyWebsockets = true;
          };
        };
      };
    };

    duckdns = {
      enable = true;
      tokenFile = config.age.secrets.duckdnsToken.path;
      domains = [
        "casindra"
        "serverdiminchiaft"
      ];
    };
  };
}
