{...}: {
  nix.settings.substituters = [
    "https://cache.nixos.org"
    # "http://192.168.0.2:5000"
  ];

  nix.settings.trusted-public-keys = [
    #"192.168.0.211:WvTxomUKz1NdvgMx2QTiE5hZF5Zd2lKV/HDPHx33iuI="
    "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
  ];

  nix.settings.trusted-substituters = [
    "http://192.168.0.2:5000"
  ];
}
