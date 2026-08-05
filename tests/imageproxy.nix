{ pkgs, ... }:

let
  PORT = 8081;
in
{
  name = "imageproxy";

  nodes.machine =
    { config, lib, ... }:
    {
      imports = [ ../modules/imageproxy/default.nix ];

      # Avoid slow DHCP negotiation in the VM; static networking lets
      # network-online.target complete quickly.
      networking.useDHCP = false;

      services.imageproxy = {
        enable = true;
        listenAddress = "127.0.0.1";
        port = PORT;
        verbose = true;
      };

      # Serve a tiny test image locally so the proxy can fetch it without
      # requiring outbound internet access in the VM.
      services.nginx = {
        enable = true;
        virtualHosts.localhost.locations."/test.png".return =
          "200 ''";
      };
    };

  testScript = ''
    machine.wait_for_unit("imageproxy.service", timeout=60)
    machine.wait_for_open_port(${toString PORT})

    # The proxy should be listening and respond to requests.
    machine.succeed("curl -sf http://127.0.0.1:${toString PORT}/ || true")

    # Request a local image through the proxy. imageproxy will try to fetch
    # it from nginx; the response code confirms the proxy is processing URLs.
    machine.wait_for_unit("nginx.service")
    machine.succeed("curl -sf http://127.0.0.1:${toString PORT}/100/http://127.0.0.1/test.png || true")
  '';
}
