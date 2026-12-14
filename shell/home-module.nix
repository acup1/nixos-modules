{config, lib, pkgs, specialArgs, ...}: let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  cfg = config.components.shell;
  termInit = import ./term-init.nix {inherit lib; term = cfg.zsh.term;};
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
          bashrcExtra = lib.mkBefore termInit;
          initExtra = starshipInit "bash";
        };
      }
      {
        id = "zsh";
        available = supported (pkgs.zsh or null);
        definitions.programs.zsh = {
          enable = true;
          # Set up terminfo before completion, ZLE and prompt hooks start.
          envExtra = lib.mkBefore termInit;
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
            ${lib.optionalString (cfg.zsh.editor != "") "export EDITOR=${lib.escapeShellArg cfg.zsh.editor}"}
            ${lib.optionalString cfg.zsh.loadSkillstoreEnv ''
              if [[ -f "$HOME/.skillstore/.env" ]]; then
                source "$HOME/.skillstore/.env"
              fi
            ''}
            ${starshipInit "zsh"}
            ${rebuilds}
            ${lib.concatLines cfg.zsh.extraInit}
          '';
        };
      }
      {id = "starship"; package = starship;}
    ])
  ];

  options.components.shell.zsh = {
    term = lib.mkOption {
      type = lib.types.str;
      default = "xterm-256color";
      description = "Terminal type for Zsh and Bash sessions. An empty value inherits TERM.";
    };
    editor = lib.mkOption {
      type = lib.types.str;
      default = "nvim";
      description = "Editor to export in interactive Zsh. An empty value inherits EDITOR.";
    };
    loadSkillstoreEnv = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Source the SkillStore environment file when it exists.";
    };
    extraInit = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Additional Zsh commands to run after the component's interactive setup.";
    };
  };
}
