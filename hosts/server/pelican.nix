{ config, ... }:
let
  domain = "casindra.duckdns.org";
  panelDomain = "pelican.${domain}";
  wingsDomain = "wings.${domain}";

  lanOnly = ''
    allow 127.0.0.1;
    allow ::1;
    allow 192.168.1.0/24;
    allow 100.64.0.0/10;
    allow fc00::/7;
    deny all;
  '';
in
{
  age.secrets = {
    pelican-app-key = {
      file = ../../secrets/pelican/app-key.age;
      owner = "root";
      group = "root";
      mode = "0400";
    };
    pelican-wings = {
      file = ../../secrets/pelican/wings.yml.age;
      owner = "root";
      group = "root";
      mode = "0400";
    };
  };

  services.pelican-panel = {
    enable = true;
    database.type = "pgsql";
    database.createLocally = true;
    webserver = "none";
    domain = "https://${panelDomain}";
    openFirewall = false;

    environment = {
      APP_TIMEZONE = "Europe/Rome";
    };

    secretEnvironmentFile = config.age.secrets.pelican-app-key.path;
  };

  services.phpfpm.pools.pelican.settings = {
    "listen.owner" = "nginx";
    "listen.group" = "nginx";
  };

  services.pelican-wings = {
    enable = true;
    openFirewall = false;
    domain = wingsDomain;

    configuration = {
      remote = "https://${panelDomain}";
      api.host = "127.0.0.1";
      api.port = 8080;
      system = {
        data = "/var/lib/pelican/volumes";
        sftp.bind_address = "0.0.0.0";
        sftp.bind_port = 2022;
      };
    };

    secretConfigurationFile = config.age.secrets.pelican-wings.path;
  };

  networking.hosts."127.0.0.1" = [
    panelDomain
    wingsDomain
  ];

  # Restrict Wings SFTP to the LAN only.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s 192.168.1.0/24 --dport 2022 -j nixos-fw-accept
  '';

  services.nginx.virtualHosts = {
    "${panelDomain}" = {
      forceSSL = true;
      useACMEHost = domain;
      extraConfig = lanOnly + "index index.php index.html;";
      root = "/var/lib/pelican/www/public";

      locations = {
        "/" = {
          tryFiles = "$uri $uri/ /index.php?$query_string";
        };

        "~ /\\.(?!well-known).*" = {
          extraConfig = "deny all;";
        };

        "~ \\.php$" = {
          extraConfig = ''
            include ${config.services.nginx.package}/conf/fastcgi_params;
            fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
            fastcgi_param HTTP_PROXY "";
            fastcgi_pass unix:${config.services.phpfpm.pools.pelican.socket};
          '';
        };
      };
    };

    "${wingsDomain}" = {
      forceSSL = true;
      useACMEHost = domain;
      extraConfig = lanOnly;
      locations."/" = {
        proxyPass = "http://127.0.0.1:8080";
        recommendedProxySettings = true;
        proxyWebsockets = true;
        extraConfig = ''
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_read_timeout 120s;
          client_max_body_size 100m;
        '';
      };
    };
  };
}
