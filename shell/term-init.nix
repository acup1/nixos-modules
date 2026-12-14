{lib, term}: lib.optionalString (term != "") ''
  # Keep the terminal capabilities of multiplexers and virtual consoles.
  if [[ $- == *i* || -t 0 ]]; then
    case "''${TERM-}" in
      screen|screen-*|tmux|tmux-*|linux|linux-*) ;;
      *) export TERM=${lib.escapeShellArg term} ;;
    esac
  fi
''
