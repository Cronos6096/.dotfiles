{
  config,
  lib,
  pkgs,
  ...
}:
let
  domain = "casindra.duckdns.org";

  lanOnly = ''
    allow 127.0.0.1;
    allow ::1;
    allow 10.0.0.0/8;
    allow 172.16.0.0/12;
    allow 192.168.0.0/16;
    allow fc00::/7;
    allow fe80::/10;
    deny all;
  '';

  mediaDir = "/data/media";
  downloadsDir = "/data/downloads";
in
{
  age.secrets = {
    bookorbit-postgres-password = {
      file = ../../secrets/bookorbit/postgres-password.age;
      owner = "andme";
      group = "media";
      mode = "0440";
    };
    bookorbit-jwt-secret = {
      file = ../../secrets/bookorbit/jwt-secret.age;
      owner = "andme";
      group = "media";
      mode = "0440";
    };
    bookorbit-setup-token = {
      file = ../../secrets/bookorbit/setup-token.age;
      owner = "andme";
      group = "media";
      mode = "0440";
    };
    bookorbit-book-request-key = {
      file = ../../secrets/bookorbit/book-request-key.age;
      owner = "andme";
      group = "media";
      mode = "0440";
    };
  };

  services.postgresql = {
    enable = true;
    extensions = ps: [ ps.pgvector ];
    ensureDatabases = [ "bookorbit" ];
    ensureUsers = [
      {
        name = "bookorbit";
        ensureDBOwnership = true;
      }
    ];
    authentication = lib.mkBefore ''
      host bookorbit bookorbit 127.0.0.1/32 scram-sha-256
    '';
  };

  systemd.tmpfiles.settings."10-books" = {
    "/var/lib/bookorbit".d = {
      user = "andme";
      group = "media";
      mode = "0770";
    };
    "${mediaDir}/books".d = {
      user = "root";
      group = "media";
      mode = "2775";
    };
    "${mediaDir}/audiobooks".d = {
      user = "root";
      group = "media";
      mode = "2775";
    };
    "${downloadsDir}/book-dock".d = {
      user = "root";
      group = "media";
      mode = "2775";
    };
  };

  systemd.services.bookorbit-db-init = {
    description = "Prepare the BookOrbit database";
    wantedBy = [ "multi-user.target" ];
    after = [
      "postgresql.service"
      "postgresql-setup.service"
    ];
    requires = [
      "postgresql.service"
      "postgresql-setup.service"
    ];
    before = [ "docker-bookorbit.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -eu
      psql=${config.services.postgresql.finalPackage}/bin/psql
      runuser=${pkgs.util-linux}/bin/runuser

      for _ in $(seq 1 60); do
        "$psql" -tAc 'SELECT 1' >/dev/null 2>&1 && break
        sleep 1
      done

      password="$(cat ${config.age.secrets.bookorbit-postgres-password.path})"
      "$runuser" -u postgres -- "$psql" -v ON_ERROR_STOP=1 -d postgres \
        -v password="$password" <<'SQL'
      ALTER ROLE bookorbit WITH LOGIN PASSWORD :'password';
      SQL

      "$runuser" -u postgres -- "$psql" -v ON_ERROR_STOP=1 -d bookorbit <<'SQL'
      CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
      CREATE EXTENSION IF NOT EXISTS pg_trgm;
      CREATE EXTENSION IF NOT EXISTS unaccent;
      CREATE EXTENSION IF NOT EXISTS vector;
      SQL
    '';
  };

  virtualisation.oci-containers.containers = {
    bookorbit = {
      image = "ghcr.io/bookorbit/bookorbit:3.11.0";
      autoStart = true;
      environment = {
        TZ = "Europe/Rome";
        NODE_ENV = "production";
        PORT = "3000";
        HOST = "0.0.0.0";
        APP_URL = "https://bookorbit.${domain}";
        CLIENT_URL = "https://bookorbit.${domain}";
        POSTGRES_HOST = "127.0.0.1";
        POSTGRES_PORT = "5432";
        POSTGRES_USER = "bookorbit";
        POSTGRES_DB = "bookorbit";
        POSTGRES_PASSWORD = "";
        POSTGRES_PASSWORD_FILE = "/run/secrets/bookorbit-postgres-password";
        JWT_SECRET = "";
        JWT_SECRET_FILE = "/run/secrets/bookorbit-jwt-secret";
        SETUP_BOOTSTRAP_TOKEN = "";
        SETUP_BOOTSTRAP_TOKEN_FILE = "/run/secrets/bookorbit-setup-token";
        BOOK_REQUEST_ENCRYPTION_KEY = "";
        BOOK_REQUEST_ENCRYPTION_KEY_FILE = "/run/secrets/bookorbit-book-request-key";
        PUID = "1000";
        PGID = "169";
        LIBRARY_BROWSE_ROOT = "/media";
        BOOK_DOCK_PATH = "/downloads/book-dock";
        NODE_MAX_OLD_SPACE_SIZE = "auto";
      };
      volumes = [
        "/var/lib/bookorbit:/data"
        "${mediaDir}:/media"
        "${downloadsDir}:/downloads"
        "${config.age.secrets.bookorbit-postgres-password.path}:/run/secrets/bookorbit-postgres-password:ro"
        "${config.age.secrets.bookorbit-jwt-secret.path}:/run/secrets/bookorbit-jwt-secret:ro"
        "${config.age.secrets.bookorbit-setup-token.path}:/run/secrets/bookorbit-setup-token:ro"
        "${config.age.secrets.bookorbit-book-request-key.path}:/run/secrets/bookorbit-book-request-key:ro"
      ];
      extraOptions = [
        "--network=host"
        "--init"
        "--read-only"
        "--tmpfs=/tmp"
        "--cap-drop=ALL"
        "--cap-add=CHOWN"
        "--cap-add=DAC_OVERRIDE"
        "--cap-add=FOWNER"
        "--cap-add=SETGID"
        "--cap-add=SETUID"
        "--security-opt=no-new-privileges:true"
      ];
    };
  };

  systemd.services.docker-bookorbit = {
    after = [ "bookorbit-db-init.service" ];
    requires = [ "bookorbit-db-init.service" ];
  };

  networking.hosts."127.0.0.1" = [ "bookorbit.${domain}" ];

  services.nginx.virtualHosts = {
    "bookorbit.${domain}" = {
      forceSSL = true;
      useACMEHost = domain;
      extraConfig = lanOnly;
      locations."/" = {
        proxyPass = "http://127.0.0.1:3000";
        recommendedProxySettings = true;
        proxyWebsockets = true;
        extraConfig = ''
          client_max_body_size 0;
          proxy_buffering off;
        '';
      };
    };
  };
}
