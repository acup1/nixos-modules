{config, lib, ...}: let
  inherit (lib) mkOption types;
  port = types.ints.between 1 65535;
  portMapping = types.coercedTo
    (types.either port (types.strMatching "[0-9]{1,5}(:[0-9]{1,5})?"))
    (value: let
      parts = lib.splitString ":" (toString value);
    in {
      localPort = lib.toIntBase10 (builtins.head parts);
      remotePort = lib.toIntBase10 (lib.last parts);
    })
    (types.submodule ({config, ...}: {
      options = {
        localPort = mkOption {
          type = port;
          description = "Port of the local service.";
        };
        remotePort = mkOption {
          type = port;
          default = config.localPort;
          defaultText = lib.literalExpression "localPort";
          description = "Port published on the FRP server.";
        };
        localAddress = mkOption {
          type = types.nullOr types.nonEmptyStr;
          default = null;
          description = "Local service address. Defaults to the client-wide localAddress.";
        };
        name = mkOption {
          type = types.nullOr types.nonEmptyStr;
          default = null;
          description = "Proxy name. Defaults to the instance name, protocol and remote port.";
        };
      };
    }));

  enabled = lib.filterAttrs (_: instance: instance.enable) config.components.frp.instances;
  proxies = lib.mapAttrs (name: instance: let
    proxy = type: mapping: {
      inherit type;
      inherit (mapping) localPort remotePort;
      name = if mapping.name == null then "${name}-${type}-${toString mapping.remotePort}" else mapping.name;
      localIP = if mapping.localAddress == null then instance.localAddress else mapping.localAddress;
    };
  in map (proxy "tcp") instance.tcpPorts ++ map (proxy "udp") instance.udpPorts) enabled;
  escapeSpecifiers = lib.replaceStrings ["%"] ["%%"];
in {
  options.components.frp.instances = mkOption {
    type = types.attrsOf (types.submodule {
      options = {
        enable = lib.mkEnableOption "this FRP client";
        serverAddress = mkOption {
          type = types.singleLineStr;
          default = "";
          description = "Hostname or IP address of the remote FRP server.";
        };
        serverPort = mkOption {
          type = port;
          default = 7000;
          description = "Port used to connect to the FRP server.";
        };
        tokenFile = mkOption {
          type = types.singleLineStr;
          default = "";
          description = "Absolute runtime path to a token file outside the Nix store.";
        };
        tokenFileFormat = mkOption {
          type = types.enum ["raw" "env"];
          default = "raw";
          description = "Use a raw token or a systemd environment file containing FRP_TOKEN.";
        };
        localAddress = mkOption {
          type = types.nonEmptyStr;
          default = "127.0.0.1";
          description = "Default address of local services for this client.";
        };
        tcpPorts = mkOption {
          type = types.listOf portMapping;
          default = [];
          example = [8080 "8081:18081"];
          description = "TCP port mappings as a port, a local:remote string, or a structured mapping.";
        };
        udpPorts = mkOption {
          type = types.listOf portMapping;
          default = [];
          example = ["5353:15353"];
          description = "UDP port mappings as a port, a local:remote string, or a structured mapping.";
        };
        protocol = mkOption {
          type = types.enum ["tcp" "quic" "kcp" "websocket" "wss"];
          default = "tcp";
          description = "Transport between the FRP client and server.";
        };
        enableTLS = mkOption {
          type = types.bool;
          default = true;
          description = "Enable TLS in the connection to the FRP server.";
        };
        poolCount = mkOption {
          type = types.ints.unsigned;
          default = 1;
          description = "Number of FRP connections to keep ready for forwarding.";
        };
        after = mkOption {
          type = types.listOf types.singleLineStr;
          default = [];
          description = "Systemd units to order before this client.";
        };
        wants = mkOption {
          type = types.listOf types.singleLineStr;
          default = [];
          description = "Systemd units to start together with this client.";
        };
      };
    });
    default = {};
    description = "Named FRP clients with independent connections and port mappings.";
  };

  config = lib.mkIf (enabled != {}) {
    assertions = lib.concatLists (lib.mapAttrsToList (name: instance: let
      proxyNames = map (proxy: proxy.name) proxies.${name};
      remotePorts = map (proxy: "${proxy.type}:${toString proxy.remotePort}") proxies.${name};
    in [
      {
        assertion = builtins.match "[A-Za-z0-9][A-Za-z0-9_.-]*" name != null;
        message = "components.frp.instances.${name} must have a valid systemd unit name.";
      }
      {
        assertion = instance.serverAddress != "";
        message = "components.frp.instances.${name}.serverAddress is required.";
      }
      {
        assertion =
          lib.hasPrefix "/" instance.tokenFile
          && !(lib.hasPrefix "${builtins.storeDir}/" instance.tokenFile)
          && !(builtins.hasContext instance.tokenFile);
        message = "components.frp.instances.${name}.tokenFile must be an absolute string path outside the Nix store.";
      }
      {
        assertion = lib.length (lib.unique proxyNames) == lib.length proxyNames;
        message = "components.frp.instances.${name} has duplicate proxy names.";
      }
      {
        assertion = lib.length (lib.unique remotePorts) == lib.length remotePorts;
        message = "components.frp.instances.${name} has duplicate remote ports for the same protocol.";
      }
    ]) enabled);

    services.frp.instances = lib.mapAttrs (name: instance: {
      enable = true;
      role = "client";
      environmentFiles = lib.optional (instance.tokenFileFormat == "env") (escapeSpecifiers instance.tokenFile);
      settings = {
        serverAddr = instance.serverAddress;
        inherit (instance) serverPort;
        loginFailExit = lib.mkDefault false;
        auth = {
          method = "token";
        } // (if instance.tokenFileFormat == "env" then {
          token = "{{ .Envs.FRP_TOKEN }}";
        } else {
          tokenSource = {
            type = "file";
            file.path = "{{ .Envs.CREDENTIALS_DIRECTORY }}/frp-token";
          };
        });
        transport = {
          inherit (instance) protocol poolCount;
          tls.enable = instance.enableTLS;
        };
        log = {
          to = lib.mkDefault "console";
          level = lib.mkDefault "info";
        };
        proxies = proxies.${name};
      };
    }) enabled;

    systemd.services = lib.mapAttrs' (name: instance:
      lib.nameValuePair "frp-${name}" {
        inherit (instance) after wants;
        unitConfig.ConditionPathExists = escapeSpecifiers instance.tokenFile;
        serviceConfig.LoadCredential = lib.mkIf (instance.tokenFileFormat == "raw") [
          "frp-token:${escapeSpecifiers instance.tokenFile}"
        ];
      }
    ) enabled;
  };
}
