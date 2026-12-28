# Servers: NixOS stable + LTS kernel, unlike the desktops (nixos-unstable).
# A host that includes this aspect must also set `instantiate` and
# `home-manager.module` to the stable inputs in modules/default.nix.
{ inputs, lib, ... }:
let
  # nix-settings registers `nixpkgs` (unstable); on these hosts it means stable.
  registry.nixpkgs.flake = lib.mkForce inputs.nixpkgs-stable;
in
{
  flake-file.inputs = {
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager-stable = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
  };

  den.aspects.stable-channel = {
    nixos =
      { pkgs, ... }:
      {
        # Default LTS series of the stable channel (ZFS-compatible).
        boot.kernelPackages = pkgs.linuxPackages;

        nix = {
          inherit registry;
          nixPath = lib.mkForce [ "nixpkgs=${inputs.nixpkgs-stable.outPath}" ];
        };
      };
    provides.to-users.homeManager = _: { nix = { inherit registry; }; };
  };
}
