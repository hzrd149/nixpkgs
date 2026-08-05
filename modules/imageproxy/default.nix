{
  config,
  lib,
  pkgs,
  utils,
  ...
}:

let
  pkg = (pkgs.callPackage ../.. { }).imageproxy;
  cfg = config.services.imageproxy;
  hardening = import ../hardening.nix;

  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  # Flags that accept a value, emitted only when the option is non-null.
  optionalFlag =
    flag: value:
    lib.optionals (value != null) [
      "-${flag}"
      value
    ];

  # Boolean flags emitted as bare "-flag" when true.
  boolFlag =
    flag: value:
    lib.optional value "-${flag}";

  # Comma-separated list flags.
  listFlag =
    flag: value:
    lib.optionals (value != [ ]) [
      "-${flag}"
      (lib.concatStringsSep "," value)
    ];

  # Duration flags (Go duration strings like "5m", "30s").
  durationToString =
    d:
    if d == null then
      null
    else if builtins.isString d then
      d
    else
      builtins.toString d;

  arguments =
    [
      "-addr"
      "${cfg.listenAddress}:${toString cfg.port}"
    ]
    ++ optionalFlag "baseURL" cfg.baseURL
    ++ optionalFlag "allowHosts" (if cfg.allowHosts == [ ] then null else lib.concatStringsSep "," cfg.allowHosts)
    ++ optionalFlag "denyHosts" (if cfg.denyHosts == [ ] then null else lib.concatStringsSep "," cfg.denyHosts)
    ++ optionalFlag "referrers" (if cfg.referrers == [ ] then null else lib.concatStringsSep "," cfg.referrers)
    ++ optionalFlag "contentTypes" (if cfg.contentTypes == [ ] then null else lib.concatStringsSep "," cfg.contentTypes)
    ++ optionalFlag "passRequestHeaders" (
      if cfg.passRequestHeaders == [ ] then null else lib.concatStringsSep "," cfg.passRequestHeaders
    )
    ++ optionalFlag "userAgent" cfg.userAgent
    ++ optionalFlag "signatureKey" (
      if cfg.signatureKey == null then null else cfg.signatureKey
    )
    ++ optionalFlag "cache" (if cfg.cache == [ ] then null else lib.concatStringsSep " " cfg.cache)
    ++ optionalFlag "timeout" (durationToString cfg.timeout)
    ++ optionalFlag "minCacheDuration" (durationToString cfg.minCacheDuration)
    ++ boolFlag "includeReferer" cfg.includeReferer
    ++ boolFlag "followRedirects" cfg.followRedirects
    ++ boolFlag "scaleUp" cfg.scaleUp
    ++ boolFlag "forceCache" cfg.forceCache
    ++ boolFlag "verbose" cfg.verbose
    ++ cfg.extraArgs;

  needsBindCapability = cfg.port < 1024;
in
{
  options.services.imageproxy = {
    enable = mkEnableOption "imageproxy, a caching and resizing image proxy";

    package = mkOption {
      type = types.package;
      default = pkg;
      defaultText = lib.literalExpression "pkgs.callPackage ./pkgs/imageproxy { }";
      description = "The imageproxy package to use.";
    };

    listenAddress = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address on which imageproxy listens. Use 0.0.0.0 to serve other machines.";
    };

    port = mkOption {
      type = types.port;
      default = 8080;
      description = "TCP port on which imageproxy listens.";
    };

    baseURL = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "https://example.com/";
      description = "Default base URL for relative remote URLs.";
    };

    allowHosts = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "example.com" "*.example.com" ];
      description = ''
        Comma-separated list of allowed remote hosts. Prefix with `*.`
        to allow all sub-domains. CIDR notation is also supported.
        If empty, all hosts are allowed.
      '';
    };

    denyHosts = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "example.com" "127.0.0.0/8" ];
      description = ''
        Comma-separated list of denied remote hosts. Prefix with `*.`
        to deny all sub-domains. CIDR notation is also supported.
      '';
    };

    referrers = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "example.com" ];
      description = ''
        Comma-separated list of allowed referring hosts. Helps prevent
        hotlinking. If empty, all referrers are allowed.
      '';
    };

    contentTypes = mkOption {
      type = types.listOf types.str;
      default = [ "image/*" ];
      example = [ "image/jpeg" "image/png" ];
      description = ''
        Comma-separated list of allowed content types. Suffix values
        with `*` for wildcard matching. Set to an empty list to proxy
        all requests regardless of content type.
      '';
    };

    passRequestHeaders = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "Authorization" "X-Custom-Header" ];
      description = "Request headers to pass through to the remote server.";
    };

    userAgent = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "my-imageproxy/1.0";
      description = "User-Agent string used by imageproxy when fetching images.";
    };

    signatureKey = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "secretkey";
      description = ''
        HMAC key used in calculating request signatures. If the value
        begins with "@", the remainder is interpreted as a file path
        containing the key. Multiple keys can be provided as a
        space-separated list for key rotation.
      '';
    };

    cache = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "memory" "/var/cache/imageproxy" ];
      description = ''
        Cache locations. Multiple caches are tiered (first cache is
        checked first). Supported values: "memory", a directory path,
        "s3://...", "gcs://...", "azure://...", "redis://...".
      '';
    };

    timeout = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "30s";
      description = "Time limit for requests served by the proxy (Go duration string).";
    };

    minCacheDuration = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "5m";
      description = "Minimum duration to cache remote images (Go duration string).";
    };

    includeReferer = mkOption {
      type = types.bool;
      default = false;
      description = "Include referer header in remote requests.";
    };

    followRedirects = mkOption {
      type = types.bool;
      default = true;
      description = "Follow HTTP redirects from remote servers.";
    };

    scaleUp = mkOption {
      type = types.bool;
      default = false;
      description = "Allow images to scale beyond their original dimensions.";
    };

    forceCache = mkOption {
      type = types.bool;
      default = false;
      description = "Ignore no-store and private directives in responses.";
    };

    verbose = mkOption {
      type = types.bool;
      default = false;
      description = "Enable verbose logging.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Open the listening TCP port in the NixOS firewall.";
    };

    extraArgs = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Additional command-line arguments passed to imageproxy.";
    };
  };

  config = mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = lib.optional cfg.openFirewall cfg.port;

    systemd.services.imageproxy = {
      description = "imageproxy - caching and resizing image proxy";
      documentation = [ "https://github.com/willnorris/imageproxy" ];
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      serviceConfig = hardening.default // hardening.allowAllIPAddresses // {
        ExecStart = utils.escapeSystemdExecArgs ([ (lib.getExe cfg.package) ] ++ arguments);
        Restart = "on-failure";
        RestartSec = "5s";
        DynamicUser = true;
        AmbientCapabilities = lib.optional needsBindCapability "CAP_NET_BIND_SERVICE";
        CapabilityBoundingSet = lib.optional needsBindCapability "CAP_NET_BIND_SERVICE";
      };
    };
  };
}
