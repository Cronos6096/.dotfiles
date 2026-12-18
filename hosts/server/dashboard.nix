{
  lib,
  ...
}:
let
  domain = "casindra.duckdns.org";

  lanOnly = ''
    allow 127.0.0.1;
    allow ::1;
    allow 10.0.0.0/8;
    allow 100.64.0.0/10;
    allow 172.16.0.0/12;
    allow 192.168.0.0/16;
    allow fc00::/7;
    allow fe80::/10;
    deny all;
  '';
in
{
  services.glance = {
    enable = true;
    settings = {
      server = {
        host = "0.0.0.0";
        port = 8085;
        proxied = true;
      };

      document.head = ''
        <style>
          .monitor-site-icon,
          .docker-container-icon {
            filter: none !important;
            opacity: 1 !important;
          }

          .cpu-temp-badge {
            margin-left: 0.8rem;
          }
        </style>
        <script>
          (() => {
            const applyTemps = () => {
              document.querySelectorAll(".widget-type-server-stats .server-stats > .flex-1").forEach((col) => {
                const header = col.querySelector(":scope > div:first-child");
                if (!header) return;

                let tempValue = null;
                for (const row of col.querySelectorAll("[data-popover-html] .flex")) {
                  const label = row.querySelector(".size-h5");
                  if (label && label.textContent.trim().startsWith("TEMP")) {
                    const value = row.querySelector(".color-highlight");
                    if (value) tempValue = value.textContent.replace(/[^0-9.-]/g, "");
                    break;
                  }
                }

                let badge = header.querySelector(".cpu-temp-badge");
                if (!tempValue) {
                  if (badge) badge.remove();
                  return;
                }

                if (!badge) {
                  badge = document.createElement("div");
                  badge.className = "cpu-temp-badge color-highlight text-very-compact";
                  const percent = header.querySelector(".margin-left-auto");
                  header.insertBefore(badge, percent);
                }

                const next = tempValue + "°C";
                if (badge.textContent !== next) badge.textContent = next;
              });
            };

            new MutationObserver(applyTemps).observe(document.documentElement, {
              childList: true,
              subtree: true,
            });
            document.addEventListener("DOMContentLoaded", applyTemps);
            setInterval(applyTemps, 2000);
          })();
        </script>
      '';

      pages = [
        {
          name = "Server";
          columns = [
            {
              size = "small";
              widgets = [
                {
                  type = "server-stats";
                  title = "Usage";
                  servers = [
                    {
                      type = "local";
                      name = "Server";
                      "cpu-temp-sensor" = "coretemp_package_id_0";
                      "hide-mountpoints-by-default" = true;
                      mountpoints = {
                        "/" = {
                          name = "Root";
                          hide = false;
                        };
                        "/data" = {
                          name = "Data";
                          hide = false;
                        };
                      };
                    }
                  ];
                }
              ];
            }
            {
              size = "full";
              widgets = [
                {
                  type = "monitor";
                  title = "Services";
                  cache = "30s";
                  sites = [
                    {
                      title = "Home Assistant";
                      url = "https://homeassistant.${domain}";
                      check-url = "http://127.0.0.1:8123/";
                      icon = "di:home-assistant";
                    }
                    {
                      title = "Jellyfin";
                      url = "https://jellyfin.${domain}";
                      check-url = "http://127.0.0.1:8096/health";
                      icon = "di:jellyfin";
                    }
                    {
                      title = "Seerr";
                      url = "https://seerr.${domain}";
                      check-url = "http://127.0.0.1:5055/";
                      icon = "di:seerr";
                    }
                    {
                      title = "Radarr";
                      url = "https://radarr.${domain}";
                      check-url = "http://127.0.0.1:7878/ping";
                      icon = "di:radarr";
                    }
                    {
                      title = "Sonarr";
                      url = "https://sonarr.${domain}";
                      check-url = "http://127.0.0.1:8989/ping";
                      icon = "di:sonarr";
                    }
                    {
                      title = "Prowlarr";
                      url = "https://prowlarr.${domain}";
                      check-url = "http://127.0.0.1:9696/ping";
                      icon = "di:prowlarr";
                    }
                    {
                      title = "qBittorrent";
                      url = "https://torrent.${domain}";
                      check-url = "http://127.0.0.1:8282/";
                      icon = "di:qbittorrent";
                    }
                    {
                      title = "BookOrbit";
                      url = "https://bookorbit.${domain}";
                      check-url = "http://127.0.0.1:3000/";
                      icon = "sh:bookorbit.png";
                    }
                  ];
                }
                {
                  type = "docker-containers";
                  title = "Containers";
                  cache = "10s";
                  containers = {
                    "home-assistant" = {
                      name = "Home Assistant";
                      description = "Home automation";
                      url = "https://homeassistant.${domain}";
                      icon = "di:home-assistant";
                    };
                    bookorbit = {
                      name = "BookOrbit";
                      description = "Book library";
                      url = "https://bookorbit.${domain}";
                      icon = "sh:bookorbit.png";
                    };
                  };
                }
              ];
            }
          ];
        }
      ];
    };
  };

  # Glance's NixOS module uses DynamicUser/PrivateUsers, which cannot access the
  # Docker socket. Run it as a dedicated system user in the docker group instead.
  systemd.services.glance = {
    after = [ "docker.service" ];
    serviceConfig = {
      DynamicUser = lib.mkForce false;
      PrivateUsers = lib.mkForce false;
      User = "glance";
      Group = "glance";
      SupplementaryGroups = [ "docker" ];
    };
  };

  users.users.glance = {
    isSystemUser = true;
    group = "glance";
    extraGroups = [ "docker" ];
  };
  users.groups.glance = { };

  networking.firewall.allowedTCPPorts = [ 8085 ];

  networking.hosts."127.0.0.1" = [ "dashboard.${domain}" ];

  services.nginx.virtualHosts."dashboard.${domain}" = {
    forceSSL = true;
    useACMEHost = domain;
    extraConfig = lanOnly;
    locations."/" = {
      proxyPass = "http://127.0.0.1:8085";
      recommendedProxySettings = true;
      proxyWebsockets = true;
      extraConfig = ''
        proxy_buffering off;
      '';
    };
  };
}
