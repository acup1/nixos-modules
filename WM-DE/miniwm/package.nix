# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "ea4baddc0246f24797132a25c0c0207d0109974299a7f1e2c852c43bc5ce9ae1";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-0elL/nwXbjkSG6tyHbNMk/fE/rYcd+t4/RcP+qWJ+UQ=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
