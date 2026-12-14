{config, lib, pkgs, ...}: let
  inherit (lib) mkOption types;
  cfg = config.components.ssh-knock;
  routes = config.components.named-proxy.routes or {};
  viaProxy = lib.filter (p: p != null) (map (r: r.sshPort) (builtins.attrValues routes));
  protectedTunnels = lib.any (r: lib.any (t: t.requireKnock) (builtins.attrValues r.tunnels))
    (builtins.attrValues routes);
  guarded = lib.unique (config.services.openssh.ports ++ viaProxy ++ cfg.extraSSHPorts);
  sequence = cfg.sequence;
  first = toString (builtins.elemAt sequence 0);
  second = toString (builtins.elemAt sequence 1);
  numbers = lib.concatMapStringsSep ", " toString;
  sets = n: ''
    set pending${n} {
      type ipv${n}_addr
      flags dynamic,timeout
      size 8192
      timeout ${toString cfg.stepSeconds}s
    }
    set allowed${n} {
      type ipv${n}_addr
      flags dynamic,timeout
      size 8192
      timeout ${toString cfg.openSeconds}s
    }
  '';
  rules = family: n: ''
    meta nfproto ipv${n} tcp dport ${first} update @pending${n} { ${family} saddr } drop
    meta nfproto ipv${n} tcp dport ${second} ${family} saddr @pending${n} update @allowed${n} { ${family} saddr } delete @pending${n} { ${family} saddr } drop
  '';
  check = pkgs.writeText "check-ssh-knock.py" ''
    import ipaddress
    import subprocess
    from http.server import BaseHTTPRequestHandler, HTTPServer

    class Check(BaseHTTPRequestHandler):
        def do_GET(self):
            allowed = False
            try:
                addr = ipaddress.ip_address(self.headers.get("X-Knock-Source", ""))
                if self.path == "/check" and "%" not in str(addr):
                    allowed = subprocess.run(
                        ["${pkgs.nftables}/bin/nft", "get", "element", "inet",
                         "ssh-knock", f"allowed{addr.version}", "{", str(addr), "}"],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2
                    ).returncode == 0
            except (ValueError, OSError, subprocess.TimeoutExpired):
                pass
            self.send_response_only(204 if allowed else 404)
            self.send_header("Content-Length", "0")
            self.end_headers()

    HTTPServer(("127.0.0.1", ${toString cfg.checkPort}), Check).serve_forever()
  '';
in {
  options.components.ssh-knock = {
    sequence = mkOption {
      type = types.nullOr (types.addCheck (types.listOf types.port)
        (ports: builtins.length ports == 2 && builtins.length (lib.unique ports) == 2));
      default = null;
      description = "Two different TCP ports, in order, from the private host configuration.";
    };
    extraSSHPorts = mkOption {
      type = types.listOf types.port;
      default = [];
      description = "Additional raw SSH ports outside OpenSSH and named-proxy.";
    };
    checkPort = mkOption {type = types.port; default = 19001;};
    stepSeconds = mkOption {type = types.ints.positive; default = 10;};
    openSeconds = mkOption {type = types.ints.positive; default = 60;};
  };

  config = lib.mkIf (sequence != null) {
    assertions = [
      {
        assertion = guarded != [] && lib.intersectLists sequence
          (guarded ++ config.networking.firewall.allowedTCPPorts ++ [cfg.checkPort]) == [];
        message = "SSH knocking requires a protected SSH port and two unused TCP ports.";
      }
    ];
    networking.nftables.enable = true;
    networking.nftables.tables.ssh-knock = {
      family = "inet";
      content = ''
        ${sets "4"}
        ${sets "6"}
        chain knocks {
          ${rules "ip" "4"}
          ${rules "ip6" "6"}
          drop
        }
        chain input {
          type filter hook input priority -20; policy accept;
          iifname "lo" return
          ct state established,related return
          tcp dport { ${numbers sequence} } tcp flags & (fin|syn|rst|ack) == syn jump knocks
          tcp dport { ${numbers sequence} } drop
          tcp dport { ${numbers guarded} } ip saddr @allowed4 return
          tcp dport { ${numbers guarded} } ip6 saddr @allowed6 return
          tcp dport { ${numbers guarded} } drop
        }
      '';
    };
    systemd.services.ssh-knock-check = lib.mkIf (viaProxy != [] || protectedTunnels) {
      description = "Check WebSocket SSH source addresses against the nftables knock sets";
      wantedBy = ["multi-user.target"];
      after = ["nftables.service"];
      serviceConfig = {
        ExecStart = "${pkgs.python3}/bin/python3 -I ${check}";
        DynamicUser = true;
        CapabilityBoundingSet = ["CAP_NET_ADMIN"];
        AmbientCapabilities = ["CAP_NET_ADMIN"];
        RestrictAddressFamilies = ["AF_INET" "AF_NETLINK"];
        NoNewPrivileges = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        PrivateTmp = true;
        Restart = "on-failure";
        RestartSec = "2s";
      };
    };
  };
}
