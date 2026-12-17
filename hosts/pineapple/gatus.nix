# Status page: checks every service and shows which ones stopped answering.
{ lib, ... }:

let
  domain = "int.deadbolt.info";

  site = group: name: path: {
    inherit group name;
    url = "https://${lib.toLower name}.${domain}${path}";
    interval = "1m";
    conditions = [
      "[STATUS] == 200"
      "[CERTIFICATE_EXPIRATION] > 168h"
    ];
  };
in
{
  services.gatus = {
    enable = true;
    settings = {
      web.port = 8080;
      ui.title = "deadbolt status";
      endpoints = [
        (site "Media" "Jellyfin" "/health")
        (site "Media" "Seerr" "/api/v1/status")
        (site "Media" "Kavita" "/")

        (site "Downloads" "Sonarr" "/ping")
        (site "Downloads" "Radarr" "/ping")
        (site "Downloads" "Lidarr" "/ping")
        (site "Downloads" "Prowlarr" "/ping")
        (site "Downloads" "Bazarr" "/")
        (site "Downloads" "Chaptarr" "/")
        (site "Downloads" "Kapowarr" "/")
        (site "Downloads" "qBit" "/")
        (site "Downloads" "Mousehole" "/web")

        (site "Infrastructure" "Traefik" "/dashboard/")
        (site "Infrastructure" "Authentik" "/-/health/live/")
        (site "Infrastructure" "Grafana" "/api/health")
        (site "Infrastructure" "Prometheus" "/-/healthy")
        (site "Infrastructure" "Duplicati" "/")
      ]
      ++
        map
          (ns: {
            group = "Infrastructure";
            name = "DNS ${ns}";
            url = ns;
            interval = "1m";
            dns = {
              query-name = "jellyfin.${domain}";
              query-type = "A";
            };
            conditions = [
              "[DNS_RCODE] == NOERROR"
              "[BODY] == 192.168.1.141"
            ];
          })
          [
            "192.168.1.11"
            "192.168.1.12"
          ];
    };
  };

  # `nix run .#pineapple-vm`: the page is at http://localhost:8090 on the desktop.
  virtualisation.vmVariant = {
    networking.firewall.allowedTCPPorts = [ 8080 ];
    virtualisation.forwardPorts = [
      {
        from = "host";
        host.port = 8090;
        guest.port = 8080;
      }
    ];
  };
}
