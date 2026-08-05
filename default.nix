{ pkgs ? import <nixpkgs> { } }:
let
  linuxOnlyPkgs = pkgs.lib.attrsets.optionalAttrs pkgs.stdenv.hostPlatform.isLinux { };
  allPlatformsPkgs = {
    cors-anywhere = pkgs.callPackage ./pkgs/cors-anywhere { };
  };
in
allPlatformsPkgs // linuxOnlyPkgs
