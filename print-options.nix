{
  pkgs,
  moduleName,
  packages,
  ...
}:
let
  finalOpts = {
    default = null;
    description = null;
    example = null;
    name = null;
    type = null;
  };

  getOpts =
    optionAttrs:
    builtins.intersectAttrs finalOpts (
      optionAttrs // { type = getType optionAttrs; }
    );

  getType =
    set:
    if builtins.hasAttr "type" set then set.type.description else null;

  buildFinalOpts =
    optionAttrSet:
    builtins.mapAttrs (name: value: (getOpts value) // { name = name; }) optionAttrSet;

  isOption = attrSet: builtins.hasAttr "default" attrSet;

  options = pkgs.callPackage ./modules/${moduleName}/default.nix {
    # minimal stub so the module evaluates its options without a full NixOS config
    config = { };
    lib = pkgs.lib;
    pkgs = pkgs;
  };
in
builtins.toJSON
  (builtins.removeAttrs
    (builtins.mapAttrs
      (
        name: value:
        if isOption value then
          (getOpts value) // { name = name; }
        else
          buildFinalOpts value
      )
      options.options)
    [ "override" "overrideDerivation" ])
