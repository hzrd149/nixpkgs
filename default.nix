{ pkgs ? import <nixpkgs> { } }:
let
  linuxOnlyPkgs = pkgs.lib.attrsets.optionalAttrs pkgs.stdenv.hostPlatform.isLinux { };
  allPlatformsPkgs = {
    cors-anywhere = pkgs.callPackage ./pkgs/cors-anywhere { };
    imageproxy = pkgs.callPackage ./pkgs/imageproxy { };
  };
in
allPlatformsPkgs // linuxOnlyPkgs
