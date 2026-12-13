# Use the compositor's own nixpkgs and Cargo locks on both desktop and TV.
# An archive also works on hosts where libgit2 cannot read Git SHA-256.
{pkgs}: let
  rev = "78cb59260991d465019f84617604c0be6633c0998716208c817af04dd14e6816";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-0+M9SfuqzmJS0MrkU6m5IgxObfw2DKeVlu1oh85QNwE=";
  };
in
  import src {system = pkgs.stdenv.hostPlatform.system;}
