{config, lib, pkgs, ...}: let
  inherit (lib) mkOption types;
  cfg = config.components.named-proxy;
  label = "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";
  domain = types.strMatching "${label}(\\.${label})+";
  port = mkOption {type = types.nullOr types.port; default = null;};
  route = types.submodule {
    options = {
      sshPort = port;
      bridgePort = port;
      webPort = port;
      webHost = mkOption {type = types.nullOr domain; default = null;};
      peerCertificate = mkOption {type = types.nullOr types.path; default = null;};
      tlsBridgePort = port;
    };
  };
  ssh = lib.filterAttrs (_: r: r.sshPort != null) cfg.routes;
  tls = lib.filterAttrs (_: r: r.peerCertificate != null) cfg.routes;
  values = builtins.attrValues cfg.routes;
  ports = keys: lib.concatMap (r: lib.filter (p: p != null) (map (k: r.${k}) keys)) values;
  listeners = ports ["bridgePort" "tlsBridgePort"];
  targets = ports ["sshPort" "webPort"];
  loopback = p: "127.0.0.1:${toString p}";

  site = name: r: lib.nameValuePair "${name}.${cfg.domain}" {
    extraConfig = lib.optionalString (r.sshPort != null) ''
      @ssh {
        path /~ssh
        header Upgrade websocket
        not header Origin *
      }
      handle @ssh {
        reverse_proxy ${loopback r.bridgePort}
      }
    '' + (if r.webPort == null then ''
      handle {
        respond 404
      }
    '' else ''
      handle {
        reverse_proxy ${loopback (if r.tlsBridgePort != null then r.tlsBridgePort else r.webPort)} {
          ${lib.optionalString (r.webHost != null) ''
            header_up Host ${r.webHost}
            header_up X-Forwarded-Host ${r.webHost}
          ''}
        }
      }
    '');
  };
  bridge = name: r: lib.nameValuePair "ssh-wss-${name}" {
    description = "SSH via WSS to ${name}";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${pkgs.websocat}/bin/websocat --binary --exit-on-eof --restrict-uri /~ssh ws-l:${loopback r.bridgePort} tcp:${loopback r.sshPort}";
      DynamicUser = true;
      NoNewPrivileges = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      PrivateTmp = true;
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };
in {
  options.components.named-proxy = {
    domain = mkOption {type = types.nullOr domain; default = null;};
    routes = mkOption {type = types.attrsOf route; default = {};};
  };

  config = lib.mkIf (cfg.routes != {}) {
    assertions = [
      {
        assertion = cfg.domain != null && lib.all (name: builtins.match label name != null) (builtins.attrNames cfg.routes);
        message = "Set a DNS domain and use DNS labels as named-proxy route names.";
      }
      {
        assertion = lib.all (r:
          (r.sshPort != null || r.webPort != null)
          && ((r.sshPort == null) == (r.bridgePort == null))
          && ((r.peerCertificate == null) == (r.tlsBridgePort == null))
          && (r.webPort != null || (r.peerCertificate == null && r.webHost == null))
        ) values;
        message = "Each route needs a complete SSH or HTTP target and matching bridge ports.";
      }
      {
        assertion = lib.length listeners == lib.length (lib.unique listeners)
          && lib.intersectLists listeners (targets ++ [80 443]) == [];
        message = "Bridge ports must be unique and separate from the targets and HTTP listeners.";
      }
    ];

    services.caddy = {
      enable = true;
      virtualHosts = lib.mapAttrs' site cfg.routes;
    };
    systemd.services = lib.mapAttrs' bridge ssh;
    services.stunnel = lib.mkIf (tls != {}) {
      enable = true;
      logLevel = lib.mkDefault "warning";
      clients = lib.mapAttrs' (name: r: lib.nameValuePair "peer-${name}" {
        accept = loopback r.tlsBridgePort;
        connect = loopback r.webPort;
        CAFile = "${r.peerCertificate}";
        verifyPeer = true;
        verifyChain = false;
        OCSPaia = false;
      }) tls;
    };
  };
}
