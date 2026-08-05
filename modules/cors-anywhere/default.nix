{ config, lib, pkgs, ... }:

with lib;

let
  pkg = (pkgs.callPackage ../.. { }).cors-anywhere;
  cfg = config.services.cors-anywhere;
  hardening = import ../hardening.nix;
in
{
  options = {
    services.cors-anywhere = {
      enable = mkEnableOption "cors-anywhere";

      package = mkOption {
        type = types.package;
        default = pkg;
        description = "The cors-anywhere package to use.";
      };

      listenAddress = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "Address the CORS Anywhere proxy listens on.";
      };

      port = mkOption {
        type = types.port;
        default = 8080;
        description = "Port the CORS Anywhere proxy listens on.";
      };

      originBlacklist = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "https://bad.example.com" ];
        description = "Origins that are blocked from using the proxy.";
      };

      originWhitelist = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [ "https://good.example.com" ];
        description = ''
          Origins that are allowed to use the proxy.
          If empty, all origins are allowed.
        '';
      };

      rateLimit = mkOption {
        type = types.str;
        default = "";
        example = "50 3 my.example.com";
        description = ''
          Rate limit in the format "<maxRequests> <perMinutes> <exempt-origin1> <exempt-origin2>...".
          Leave empty to disable rate limiting.
        '';
      };

      requireHeader = mkOption {
        type = types.listOf types.str;
        default = [
          "origin"
          "x-requested-with"
        ];
        description = "Headers that must be present for the proxy to accept the request.";
      };

      removeHeaders = mkOption {
        type = types.listOf types.str;
        default = [
          "cookie"
          "cookie2"
        ];
        description = "Headers to strip from the proxied request.";
      };

      redirectSameOrigin = mkOption {
        type = types.bool;
        default = true;
        description = "Redirect same-origin requests instead of proxying them.";
      };
    };
  };

  config = mkIf cfg.enable {
    users = {
      users.cors-anywhere = {
        isSystemUser = true;
        group = "cors-anywhere";
      };
      groups.cors-anywhere = { };
    };

    systemd.services.cors-anywhere = {
      description = "CORS Anywhere proxy";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      environment = {
        HOST = cfg.listenAddress;
        PORT = toString cfg.port;
        CORSANYWHERE_BLACKLIST = lib.concatStringsSep "," cfg.originBlacklist;
        CORSANYWHERE_WHITELIST = lib.concatStringsSep "," cfg.originWhitelist;
        CORSANYWHERE_RATELIMIT = cfg.rateLimit;
      };

      serviceConfig = hardening.default // hardening.allowAllIPAddresses // {
        ExecStart = "${cfg.package}/bin/cors-anywhere";
        Restart = "always";
        RestartSec = 5;
        DynamicUser = true;
        User = "cors-anywhere";
        Group = "cors-anywhere";
      };
    };
  };
}
