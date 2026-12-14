{config, lib, pkgs, ...}: let
  inherit (lib) mkOption types;
  cfg = config.components.named-proxy;
  guard = config.components.ssh-knock or {};
  knocking = (guard.sequence or null) != null;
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
      tunnels = mkOption {
        default = {};
        type = types.attrsOf (types.submodule {
          options = {
            protocol = mkOption {type = types.enum ["tcp" "udp"];};
            port = mkOption {type = types.port;};
            bridgePort = mkOption {type = types.port;};
            requireKnock = mkOption {type = types.bool; default = false;};
          };
        });
      };
    };
  };
  ssh = lib.filterAttrs (_: r: r.sshPort != null) cfg.routes;
  tls = lib.filterAttrs (_: r: r.peerCertificate != null) cfg.routes;
  values = builtins.attrValues cfg.routes;
  ports = keys: lib.concatMap (r: lib.filter (p: p != null) (map (k: r.${k}) keys)) values;
  tunnels = lib.concatLists (lib.mapAttrsToList (host: r:
    lib.mapAttrsToList (key: t: t // {inherit host key;}) r.tunnels
  ) cfg.routes);
  listeners = ports ["bridgePort" "tlsBridgePort"] ++ map (t: t.bridgePort) tunnels;
  targets = ports ["sshPort" "webPort"] ++ map (t: t.port) tunnels;
  loopback = p: "127.0.0.1:${toString p}";
  authorize = ''
    forward_auth ${loopback guard.checkPort} {
      uri /check
      header_up X-Knock-Source {remote_host}
    }
  '';
  handle = key: bridgePort: protected: ''
    @${key} {
      path /~${key}
      header Upgrade websocket
      not header Origin *
    }
    handle @${key} {
      ${lib.optionalString protected authorize}
      reverse_proxy ${loopback bridgePort}
    }
  '';

  site = name: r: lib.nameValuePair "${name}.${cfg.domain}" {
    extraConfig = lib.optionalString (r.sshPort != null) (handle "ssh" r.bridgePort knocking)
    + lib.concatStrings (lib.mapAttrsToList (key: t: handle key t.bridgePort (knocking && t.requireKnock)) r.tunnels)
    + (if r.webPort == null then ''
      handle {
        respond 404
      }
    '' else ''
      handle {
        reverse_proxy ${loopback (if r.tlsBridgePort != null then r.tlsBridgePort else r.webPort)} {
          ${lib.optionalString (r.webHost != null) ''
            header_up Host ${r.webHost}
            header_down Location "^https?://${lib.replaceStrings ["."] ["[.]"] r.webHost}(/.*)$" "https://${name}.${cfg.domain}$1"
          ''}
        }
      }
    '');
  };
  bridge = name: key: listen: protocol: target: lib.nameValuePair "${key}-wss-${name}" {
    description = "WebSocket bridge to ${name} (${key})";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${pkgs.websocat}/bin/websocat --binary --exit-on-eof --restrict-uri /~${key} ws-l:${loopback listen} ${protocol}:${loopback target}";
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
          (r.sshPort != null || r.webPort != null || r.tunnels != {})
          && ((r.sshPort == null) == (r.bridgePort == null))
          && ((r.peerCertificate == null) == (r.tlsBridgePort == null))
          && (r.webPort != null || (r.peerCertificate == null && r.webHost == null))
        ) values;
        message = "Each route needs a complete SSH or HTTP target and matching bridge ports.";
      }
      {
        assertion = lib.all (t: t.key != "ssh" && builtins.match label t.key != null
          && (!t.requireKnock || knocking)
          && !(t.protocol == "tcp" && lib.elem t.port (ports ["sshPort"]))) tunnels;
        message = "Use unique tunnel names, keep SSH on its own route and enable required access checks.";
      }
      {
        assertion = lib.length listeners == lib.length (lib.unique listeners)
          && lib.intersectLists listeners (targets ++ [80 443] ++ lib.optional knocking guard.checkPort) == [];
        message = "Bridge ports must be unique and separate from the targets and HTTP listeners.";
      }
    ];

    services.caddy = {
      enable = true;
      virtualHosts = lib.mapAttrs' site cfg.routes;
    };
    systemd.services = lib.mapAttrs' (name: r: bridge name "ssh" r.bridgePort "tcp" r.sshPort) ssh
      // lib.listToAttrs (map (t: bridge t.host t.key t.bridgePort t.protocol t.port) tunnels);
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
