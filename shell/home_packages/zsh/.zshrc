[[ -o interactive ]] || return

typeset -U path
if [[ "$OSTYPE" == darwin* ]]; then
  wakeup() { sudo pmset -a disablesleep 1; }
  wakedown() { sudo pmset -a disablesleep 0; }

  if [[ -d /opt/homebrew/bin ]]; then
    path=(/opt/homebrew/bin "${path[@]}")
  fi
fi
path=("$HOME/.local/bin" "${path[@]}")

alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias c='clear'
alias ..='cd ..'
alias n='nvim'
alias nv='nvim'
alias py='python3'
alias pm='sudo pacman --noconfirm'
alias yy='yay --noconfirm'
alias cmatrix='cmatrix -C white'
alias neofetch='c && neofetch && read'
alias hde='hyprctl dispatch exec'
alias du='du -sh'
alias ns='nix-shell'
alias nd='nix develop'
alias pwrff='poweroff'
alias nixcleanup='sudo nix-collect-garbage -d'

bindkey -s '^L' 'ls -la^M'
bindkey -s '^U' 'c^M'
bindkey -s '^Y' 'yazi^M'
bindkey -s '^B' 'btop^M'
bindkey -s '^Z' 'fg^M'
bindkey -s '^N' 'fastfetch^M'
bindkey -s '^T' 'du .^M'
bindkey -s '^P' 'clear && pokemon-colorscripts -r -b^M'

export NIXPKGS_ALLOW_UNFREE=1
export EDITOR=nvim
export SHELL=zsh

if [[ -f "$HOME/.skillstore/.env" ]]; then
  source "$HOME/.skillstore/.env"
fi

export TERM=xterm-256color
