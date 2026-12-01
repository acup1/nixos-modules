{config, lib, pkgs, specialArgs, ...}: let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  cfg = config.components.shell;
  supported = import ../lib/package-supported.nix pkgs;
  flakePath = specialArgs.flakeDir or null;
  integratedHome = specialArgs ? osConfig;
  username = specialArgs.username or config.home.username;
  flakeRef = toString flakePath;
  systemConfigurations =
    if isDarwin
    then specialArgs.self.darwinConfigurations or {}
    else specialArgs.self.nixosConfigurations or {};
  systemNames = builtins.attrNames systemConfigurations;
  systemFlake = lib.escapeShellArg (
    if builtins.length systemNames == 1 && !lib.hasInfix "#" flakeRef
    then "${flakeRef}#${builtins.head systemNames}"
    else flakeRef
  );
  homeFlake = lib.escapeShellArg "${builtins.head (lib.splitString "#" flakeRef)}#${username}";
  rebuildCommand = if isDarwin then "darwin-rebuild" else "nixos-rebuild";
  selectorEnv = lib.optionalString (!integratedHome) ''NIXOS_BASE_CONFIG="''${NIXOS_BASE_CONFIG:-$HOME/.config/config.nix}" '';
  starship = pkgs.starship or null;
  starshipExe = lib.escapeShellArg (lib.getExe starship);
  starshipInit = shell: lib.optionalString (cfg.enabledPackages.starship && supported starship) ''
    # Starship embeds its executable path in the prompt hooks.
    if [[ -x ${starshipExe} ]] && _shell_starship_init="$(${starshipExe} init ${shell} --print-full-init)"; then
      eval "$_shell_starship_init"
    fi
    unset _shell_starship_init
  '';
  rebuilds = lib.optionalString (flakePath != null) ''
    nixrebuild() {
      ${selectorEnv}sudo --preserve-env=NIXOS_BASE_CONFIG ${rebuildCommand} switch --impure --flake ${systemFlake}
    }
    nixhomerebuild() {
      ${if integratedHome then "nixrebuild" else "home-manager switch --impure --flake ${homeFlake}"}
    }
    alias nixfullrebuild='nixrebuild && ${lib.optionalString (!integratedHome) "nixhomerebuild && "}nixcleanup'
  '';
in {
  imports = [
    (import ../terminal/profile.nix "shell" "home")
    (import ../lib/package-options.nix "shell" [
      {
        id = "bash";
        available = cfg.standalone && supported (pkgs.bash or null);
        definitions.programs.bash = {
          enable = true;
          initExtra = starshipInit "bash";
        };
      }
      {
        id = "zsh";
        available = supported (pkgs.zsh or null);
        definitions.programs.zsh = {
          enable = true;
          autosuggestion = {
            enable = true;
            strategy = lib.mkDefault ["history"];
          };
          syntaxHighlighting.enable = true;
          enableCompletion = true;
          history = {
            size = lib.mkDefault 10000;
            ignoreDups = lib.mkDefault true;
            ignoreSpace = lib.mkDefault true;
            share = lib.mkDefault true;
          };
          initContent = ''
            ${builtins.readFile ./home_packages/zsh/.zshrc}
            ${starshipInit "zsh"}
            ${rebuilds}
          '';
        };
      }
      {id = "starship"; package = starship;}
    ])
  ];
}
