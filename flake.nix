{
  description = "A collection of Nix packages and modules";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
      mkTest =
        testModule: system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        pkgs.testers.runNixOSTest (import testModule);
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        import ./default.nix { inherit pkgs; }
      );

      lib = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          # Add reusable lib functions here, e.g.:
          # mkFrontend = { ... }: pkgs.callPackage ./pkgs/some-pkg { }.frontend { ... };
        }
      );

      nixosModules = {
        default = import ./modules;
        cors-anywhere = import ./modules/cors-anywhere;
        imageproxy = import ./modules/imageproxy;
      };

      checks = forAllSystems (
        system:
        let
          isLinux = builtins.elem system [
            "x86_64-linux"
            "aarch64-linux"
          ];
          linuxChecks =
            if isLinux then
              {
                cors-anywhere = mkTest ./tests/cors-anywhere.nix system;
                imageproxy = mkTest ./tests/imageproxy.nix system;
              }
            else
              { };
        in
        linuxChecks
      );

      options =
        let
          pkgs = import nixpkgs { system = "x86_64-linux"; };
          packages = self.packages.x86_64-linux;
        in
        {
          cors-anywhere = pkgs.callPackage ./print-options.nix {
            inherit packages;
            moduleName = "cors-anywhere";
          };
          imageproxy = pkgs.callPackage ./print-options.nix {
            inherit packages;
            moduleName = "imageproxy";
          };
        };
    };
}
