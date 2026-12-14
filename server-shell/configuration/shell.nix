{config, lib, pkgs, username, flakeDir, ...}: let
  termInit = import ../../shell/term-init.nix {
    inherit lib;
    term = config.components.server-shell.term;
  };
in {
  options.components.server-shell.term = lib.mkOption {
    type = lib.types.str;
    default = "xterm-256color";
    description = "Terminal type on interactive login. Leave empty to inherit TERM.";
  };

  config = {
    users.users.${username}.shell = pkgs.zsh;
    environment.systemPackages = [pkgs.starship pkgs.btop pkgs.python3 pkgs.vim];
    programs.zsh = {
      enable = true;
      enableCompletion = true;
      shellInit = lib.mkBefore termInit;
      interactiveShellInit = ''
        export EDITOR=vim
        HISTFILE="$HOME/.zsh_history"
        HISTSIZE=10000
        SAVEHIST=10000
        setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY
        source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
        bindkey -s '^L' 'ls -la^M'
        bindkey -s '^U' 'c^M'
        bindkey -s '^B' 'btop^M'
        bindkey -s '^Z' 'fg^M'
        bindkey -s '^T' 'du .^M'
        source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
      '';
      promptInit = ''eval "$(${pkgs.starship}/bin/starship init zsh)"'';
      shellAliases = {
        ls = "ls --color=auto";
        grep = "grep --color=auto";
        c = "clear";
        ".." = "cd ..";
        n = "vim";
        nv = "vim";
        py = "python3";
        du = "du -sh";
        ns = "nix-shell";
        nd = "nix develop";
        nixrebuild = "${lib.optionalString (username != "root") "sudo "}nixos-rebuild switch --impure --flake ${lib.escapeShellArg (toString flakeDir)}";
      };
    };
    programs.bash.interactiveShellInit = lib.mkBefore termInit;
  };
}
