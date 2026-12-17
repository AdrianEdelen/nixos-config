# Gatus reports a service as healthy, then as down once that service stops.
{ ... }:
{
  name = "gatus";

  nodes.machine =
    { lib, ... }:
    {
      imports = [ ../hosts/pineapple/gatus.nix ];
      services.gatus.settings.endpoints = lib.mkForce [
        {
          name = "fake";
          url = "http://localhost:9000";
          interval = "2s";
          conditions = [ "[STATUS] == 200" ];
        }
      ];
      services.static-web-server = {
        enable = true;
        listen = "[::]:9000";
        root = "/etc";
        configuration.general.directory-listing = true;
      };
    };

  testScript = ''
    import json

    def healthy(_):
        out = machine.succeed("curl -sf http://localhost:8080/api/v1/endpoints/statuses")
        return json.loads(out)[0]["results"][-1]["success"]

    machine.wait_for_unit("gatus.service")
    machine.wait_for_open_port(9000)
    machine.wait_for_open_port(8080)

    with subtest("a running service is healthy"):
        retry(healthy, timeout_seconds=60)

    with subtest("a stopped service is reported as down"):
        machine.succeed("systemctl stop static-web-server.socket static-web-server.service")
        retry(lambda last: not healthy(last), timeout_seconds=60)
  '';
}
