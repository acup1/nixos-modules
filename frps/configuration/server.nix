{config, lib, pkgs, ...}: let
  inherit (lib) mkOption types;
  cfg = config.components.frps;
  port = default: mkOption {type = types.port; inherit default;};
  domain = "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";

  routes = builtins.attrValues (config.components.named-proxy.routes or {});
  targets = lib.unique (lib.concatMap (route:
    lib.optional (route.sshPort != null) route.sshPort
    ++ lib.optional (route.webPort != null && route.webPort != cfg.frpHttpPort) route.webPort
    ++ map (t: t.port) (builtins.attrValues route.tunnels)
  ) routes);
  listeners = [cfg.httpPort 443 cfg.frpHttpPort cfg.bindPort cfg.alternateTCPPort cfg.webSocketPort];
in {
  options.components.frps = {
    domain = mkOption {
      type = types.nullOr (types.strMatching "${domain}(\\.${domain})+");
      default = null;
      description = "Base domain for FRP HTTP hosts. Set to enable the relay.";
    };
    envFile = mkOption {
      type = types.strMatching "/.*";
      default = "/etc/frp.env";
      description = "Absolute runtime path to the FRP_TOKEN environment file.";
    };
    name = mkOption {type = types.addCheck (types.strMatching "[a-zA-Z0-9_-]+") (s: s != "websocket"); default = "server";};
    httpPort = port 80;
    frpHttpPort = port 8080;
    bindAddr = mkOption {type = types.str; default = "0.0.0.0";};
    bindPort = port 7000;
    alternateTCPPort = port 8443;
    webSocketPort = port 17000;
    quicPort = port 7000;
    maxPoolCount = mkOption {type = types.ints.positive; default = 5;};
    udpPacketSize = mkOption {type = types.ints.positive; default = 1500;};
    logLevel = mkOption {type = types.enum ["trace" "debug" "info" "warn" "error"]; default = "info";};
  };

  config = lib.mkIf (cfg.domain != null) {
    assertions = [
      {
        assertion = targets != [] && (config.components.named-proxy.domain or null) == cfg.domain;
        message = "FRPS requires named-proxy routes on the same domain and a non-empty port allowlist.";
      }
      {
        assertion = lib.length listeners == lib.length (lib.unique listeners)
          && lib.intersectLists targets listeners == [];
        message = "FRPS control and proxy ports must be distinct.";
      }
    ];
    networking.nftables.enable = true;
    networking.firewall = {
      enable = true;
      allowedTCPPorts = [cfg.bindPort cfg.alternateTCPPort cfg.httpPort 443];
      allowedUDPPorts = [cfg.quicPort];
    };

    services.frp.instances.${cfg.name} = {
      enable = true;
      role = "server";
      environmentFiles = [cfg.envFile];
      settings = {
        inherit (cfg) bindAddr bindPort udpPacketSize;
        quicBindPort = cfg.quicPort;
        proxyBindAddr = "127.0.0.1";
        allowPorts = map (single: {inherit single;}) targets;
        vhostHTTPPort = cfg.frpHttpPort;
        subDomainHost = cfg.domain;
        auth = {
          method = "token";
          token = "{{ .Envs.FRP_TOKEN }}";
        };
        transport = {
          inherit (cfg) maxPoolCount;
          tls.force = true;
        };
        log = {
          to = "console";
          level = cfg.logLevel;
        };
      };
    };

    services.caddy = {
      enable = true;
      globalConfig = ''
        http_port ${toString cfg.httpPort}
      '';
      virtualHosts."${cfg.domain}".extraConfig = ''
        @frpControl {
          path /~!frp
          header Upgrade websocket
        }
        handle @frpControl {
          reverse_proxy 127.0.0.1:${toString cfg.webSocketPort}
        }
        handle {
          respond 404
        }
      '';
    };

    systemd.sockets.frp-alternate = {
      description = "Alternate TCP listener for FRP";
      wantedBy = ["sockets.target"];
      socketConfig.ListenStream = "0.0.0.0:${toString cfg.alternateTCPPort}";
    };

    systemd.services = {
      frp-alternate = {
        description = "Relay alternate TCP port to FRP";
        requires = ["frp-${cfg.name}.service"];
        after = ["frp-${cfg.name}.service"];
        serviceConfig = {
          ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:${toString cfg.bindPort}";
          DynamicUser = true;
          NoNewPrivileges = true;
        };
      };
    };

    # WSS terminates TLS in Caddy. The native FRP WebSocket listener
    # accepts the client's binary payloads inside WebSocket text frames.
    services.frp.instances.websocket = {
      enable = true;
      role = "server";
      environmentFiles = [cfg.envFile];
      settings = {
        bindAddr = "127.0.0.1";
        bindPort = cfg.webSocketPort;
        proxyBindAddr = "127.0.0.1";
        inherit (cfg) udpPacketSize;
        inherit (config.services.frp.instances.${cfg.name}.settings) allowPorts auth log;
        transport.maxPoolCount = cfg.maxPoolCount;
      };
    };
  };
}
