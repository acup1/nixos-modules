# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "9bd70e579eecfc6bb8039f23ae8c360da685cc9bc7a8811d77d51fd8b4cdc9f4";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-fII6V2KvdAJP7pOIzNC4ZdO1TDrAaod0bAMyYl3yu7s=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
