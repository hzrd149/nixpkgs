{ pkgs, ... }:

let
  PORT = 8080;
in
{
  name = "cors-anywhere";

  nodes.machine =
    { config, lib, ... }:
    {
      imports = [ ../modules/cors-anywhere/default.nix ];

      networking.useDHCP = false;

      services.cors-anywhere = {
        enable = true;
        listenAddress = "127.0.0.1";
        port = PORT;
        originWhitelist = [ ];
        rateLimit = "";
      };
    };

  testScript = ''
    machine.wait_for_unit("cors-anywhere.service", timeout=15)
    machine.wait_for_open_port(${toString PORT})

    # The homepage should show usage text
    homepage = machine.succeed("curl -s http://127.0.0.1:${toString PORT}/")
    print(homepage)
    assert "CORS Anywhere" in homepage or "cors-anywhere" in homepage.lower() or "Usage" in homepage

    # A proxied request should include CORS headers
    response = machine.succeed("curl -si -H 'Origin: http://example.com' -H 'X-Requested-With: XMLHttpRequest' http://127.0.0.1:${toString PORT}/http://example.com/")
    print(response)
    assert "access-control-allow-origin" in response.lower()
  '';
}
