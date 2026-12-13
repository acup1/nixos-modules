{config, lib, pkgs, username, ...}: let
  cfg = config.components.TV.miniwm;
  miniwm = import ../../WM-DE/miniwm/package.nix {inherit pkgs;};
  iface = lib.escapeShellArg cfg.remoteInterface;
  subnet = lib.escapeShellArg cfg.remoteSubnet;
  # The URL contains a session secret. Keep it out of the store, argv and journal.
  pair = pkgs.writeShellScriptBin "miniwm-pair" ''
    set -eu
    umask 077
    link="$XDG_RUNTIME_DIR/miniwm-remote.url"
    systemctl --user start miniwm-remote.service
    for i in {1..60}; do
      test -s "$link" && break
      sleep .1
    done
    if ! test -s "$link"; then
      echo "miniWM TV or Wi-Fi unavailable" >&2
      exit 1
    fi
    if test "''${1:-}" = --screen; then
      image=$(mktemp "$XDG_RUNTIME_DIR/miniwm-pair-XXXXXX.png")
      trap 'rm -f "$image"' EXIT
      ${pkgs.qrencode}/bin/qrencode -m 5 -s 12 -o "$image" < <(tr -d '\n' < "$link")
      timeout 60 ${pkgs.imv}/bin/imv-wayland -f -s none "$image" || true
    else
      ${pkgs.qrencode}/bin/qrencode -t ANSIUTF8 < <(tr -d '\n' < "$link")
      cat "$link"
    fi
  '';
  remote = pkgs.writeShellScript "miniwm-remote-session" ''
    set -eu
    umask 077
    link="$XDG_RUNTIME_DIR/miniwm-remote.url"
    address() {
      ${pkgs.iproute2}/bin/ip -4 -o addr show dev ${iface} scope global to ${subnet} |
        ${pkgs.gawk}/bin/awk '{split($4, a, "/"); print a[1]; exit}'
    }
    found=
    for socket in "$XDG_RUNTIME_DIR"/wayland-*.miniwm; do
      if test -S "$socket"; then
        name=''${socket##*/}
        export WAYLAND_DISPLAY=''${name%.miniwm}
        ${miniwm}/bin/miniwm ctl state >/dev/null 2>&1 && { found=yes; break; }
      fi
    done
    test -n "$found"
    addr=$(address)
    test -n "$addr"
    ${miniwm}/bin/miniwm-remote web --listen "$addr" --port 8791 > "$link" &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true; rm -f "$link"' EXIT
    while kill -0 "$pid" 2>/dev/null && test -S "$socket" && test "$(address)" = "$addr"; do
      sleep 4
    done
  '';
in {
  options.components.TV.miniwm = {
    remoteInterface = lib.mkOption {
      type = lib.types.strMatching "[a-zA-Z0-9._-]*";
      default = "";
      description = "Home network interface for the optional phone remote.";
    };
    remoteSubnet = lib.mkOption {
      type = lib.types.strMatching "((10[.][0-9]{1,3}|192[.]168|172[.](1[6-9]|2[0-9]|3[01]))[.][0-9]{1,3}[.][0-9]{1,3}/(1[6-9]|2[0-9]|3[0-2]))?";
      default = "";
      description = "Private IPv4 subnet in CIDR notation for the phone remote.";
    };
  };

  config = lib.mkIf (config.components.TV.enabledPackages.miniwm
    && cfg.remoteInterface != "" && cfg.remoteSubnet != "") {
    components.TV.packages = [pair];
    components.TV.miniwm.extraConfig = lib.mkAfter ''
      bind Super+p tv-key pair
      tv-pair exec ${pair}/bin/miniwm-pair --screen
    '';
    systemd.user.services.miniwm-remote = {
      description = "miniWM remote for the local TV session";
      unitConfig.ConditionUser = username;
      path = [pkgs.coreutils];
      serviceConfig = {
        ExecStart = remote;
        ExecStopPost = "${pkgs.coreutils}/bin/rm -f %t/miniwm-remote.url";
        UMask = "0077";
        NoNewPrivileges = true;
      };
    };
    networking.firewall.extraCommands = ''
      iptables -w -A nixos-fw -i ${iface} -s ${subnet} -p tcp --dport 8791 -j nixos-fw-accept
    '';
  };
}
