{
  config,
  lib,
  pkgs,
  ...
}:

let
  ivanti = pkgs.ivanti-secure-access;
in
{
  options.services.ivanti-secure-access.enable =
    lib.mkEnableOption "the Ivanti Secure Access client";

  config = lib.mkIf config.services.ivanti-secure-access.enable {
    services.dbus.packages = [ ivanti ];

    systemd.tmpfiles.rules = [
      "d /opt 0755 root root -"
      "L+ /opt/ip - - - - ${pkgs.iproute2}/bin/ip"
      "L+ /opt/nmcli - - - - ${config.networking.networkmanager.package}/bin/nmcli"
      "L+ /opt/dmidecode - - - - ${pkgs.dmidecode}/bin/dmidecode"
      "L+ /opt/gio - - - - ${pkgs.glib}/bin/gio"
      "d /var/lib/pulsesecure 0755 root root -"
      "d /var/lib/pulsesecure/pulse 0755 root root -"
      "d /var/log/pulsesecure 0755 root root -"
      "d /var/log/pulsesecure/logging 0755 root root -"
    ];

    systemd.services.pulsesecure = {
      description = "Ivanti Secure Access Service";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];
      preStart = ''
        rm -rf /opt/pulsesecure
        mkdir -p /opt
        cp -a --no-preserve=ownership ${ivanti}/opt/pulsesecure /opt/pulsesecure
        chmod -R u+rwX /opt/pulsesecure
      '';
      path = [
        pkgs.openresolv
        pkgs.iproute2
        config.networking.networkmanager.package
        pkgs.procps
        pkgs.util-linux
        pkgs.coreutils
      ];
      serviceConfig = {
        Type = "forking";
        Restart = "always";
        RestartSec = 1;
        User = "root";
        ExecStart = "${ivanti}/opt/pulsesecure/bin/startup.sh start";
        ExecStop = "${ivanti}/opt/pulsesecure/bin/startup.sh stop";
      };
    };

    environment.systemPackages = [ ivanti ];
  };
}
