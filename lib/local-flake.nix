src: let
  source = builtins.fetchTree {
    type = "github";
    owner = "NixOS";
    repo = "flake-compat";
    rev = "5edf11c44bc78a0d334f6334cdaf7d60d732daab";
    narHash = "sha256-vNpUSpF5Nuw8xvDLj2KCwwksIbjua2LZCqhV1LNRDns=";
  };
  load = import (source.outPath + "/default.nix");
in
  # Read the lock graph through the evaluator. A path: ref would open the
  # host filesystem, where a source in the installer's rooted store may be absent.
  (load {src.outPath = src;}).outputs
