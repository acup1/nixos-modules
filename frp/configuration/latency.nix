{config, lib, pkgs, ...}: let
  inherit (lib) types;
  cfg = config.components.frp.preferFastest;
  clients = config.services.frp.instances;
  endpoint = types.addCheck (types.strMatching "(tcp|quic|wss):[0-9]{1,5}") (s: let
    port = lib.toIntBase10 (lib.last (lib.splitString ":" s));
  in port > 0 && port <= 65535);
  selected = lib.filterAttrs (_: endpoints: endpoints != []) cfg;
  valid = name: let c = clients.${name} or {}; in
    (c.enable or false) && (c.role or "") == "client" && (c.extraConfig or "") == ""
    && (c.settings.serverAddr or "") != ""
    && (c.settings.transport.tls.enable or true)
    && builtins.elem (c.settings.transport.protocol or "tcp") ["tcp" "wss" "quic"];
in {
  options.components.frp.preferFastest = lib.mkOption {
    type = types.attrsOf (types.listOf endpoint);
    default = {};
    description = "Additional TLS-protected endpoints for each frpc instance, as protocol:port on its own server.";
  };

  config = lib.mkIf (selected != {}) {
    assertions = lib.mapAttrsToList (name: _: {
      assertion = valid name;
      message = "FRP latency selection requires an enabled TCP, QUIC or WSS client with TLS, structured settings and no extraConfig.";
    }) selected;
    systemd.services = lib.mapAttrs' (name: extra: let
      unit = "frp-${name}";
      spec = pkgs.writeText "${unit}-latency.json" (builtins.toJSON {
        settings = clients.${name}.settings;
        inherit extra;
      });
    in lib.nameValuePair unit (lib.mkIf (valid name) {
      serviceConfig = {
        RuntimeDirectory = unit;
        RuntimeDirectoryMode = "0700";
        ExecStart = lib.mkForce "${pkgs.python3}/bin/python3 -I -u ${../select-server.py} ${config.services.frp.package}/bin/frpc ${spec}";
        RestartSec = lib.mkForce 5;
      };
    })) selected;
  };
}
