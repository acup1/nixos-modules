{config, lib, pkgs, username, ...}: let
  cfg = config.components.TV.miniwm;
  miniwm = import ../../WM-DE/miniwm/package.nix {inherit pkgs;};

  # The compositor sets WAYLAND_DISPLAY for its own children. Import the real
  # socket name only after the backend has started, including on nested runs.
  ready = pkgs.writeShellScript "miniwm-tv-ready" ''
    set -eu
    ${miniwm}/bin/miniwm ctl tv-key home
    ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd \
      WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE || true
    ${lib.optionalString (cfg.gamepad != "") ''
      device=${lib.escapeShellArg cfg.gamepad}
      ${pkgs.coreutils}/bin/tail --pid="$PPID" -f /dev/null &
      watcher=$!
      while kill -0 "$watcher" 2>/dev/null; do
        if [ -r "$device" ]; then
          ${miniwm}/bin/miniwm-remote input "$device" &
          listener=$!
          wait -n "$watcher" "$listener" || true
          kill "$listener" 2>/dev/null || true
        fi
        sleep 2
      done
    ''}
  '';
  tvConfig = pkgs.writeText "miniwm-tv.conf" ''
    startup exec ${ready}
    bar off
    layout floating
    bind Super+b tv-key home
    bind Super+space tv-key menu
    bind Super+s tv-key settings
    bind Super+slash help
    bind Super+q close
    bind XF86AudioRaiseVolume exec wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
    bind XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
    bind XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    ${cfg.extraConfig}
  '';
  launcher = pkgs.writeShellScriptBin "miniwm-tv" ''
    export XDG_CURRENT_DESKTOP=miniWM
    export XDG_SESSION_TYPE=wayland
    export NIXOS_OZONE_WL=1 MOZ_ENABLE_WAYLAND=1 QT_QPA_PLATFORM=wayland
    export PATH="${lib.makeBinPath [pkgs.wireplumber pkgs.networkmanager pkgs.bluez pkgs.systemd]}:$PATH"
    exec ${miniwm}/bin/miniwm --tv -c ${tvConfig} "$@"
  '';
  session = import ../../WM-DE/miniwm/session.nix {
    inherit pkgs;
    name = "miniwm-tv";
    title = "miniWM TV";
    command = "${launcher}/bin/miniwm-tv";
  };
in {
  options.components.TV.miniwm = {
    gamepad = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Optional evdev joystick path for miniWM TV.";
    };
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Additional miniWM TV bindings, tv-app and tv-command entries.";
    };
  };

  imports = [(import ../../lib/package-options.nix "TV" [{
    id = "miniwm";
    default = config.components.miniwm.enabledPackages.miniwm or false;
    package = miniwm;
    definitions = {
      components.TV.packages = [launcher];
      hardware.graphics.enable = true;
      services.displayManager = {
        sessionPackages = [session];
        defaultSession = "miniwm-tv";
        autoLogin = {enable = true; user = username;};
        sddm = lib.mkIf (!config.services.displayManager.gdm.enable) {
          enable = true;
          wayland.enable = true;
        };
      };
    };
  }])];
}
