{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.ivanti-secure-access;
  idleStop = pkgs.writeShellScript "pulsesecure-idle-stop" ''
    if systemctl is-active --quiet pulsesecure.service \
      && ! pgrep -x pulseUI >/dev/null \
      && ! ip link show tun0 >/dev/null 2>&1; then
      systemctl stop pulsesecure.service
    fi
  '';
in
{
  options.services.ivanti-secure-access = {
    enable = lib.mkEnableOption "the Ivanti Secure Access client";

    package = lib.mkPackageOption pkgs "ivanti-secure-access" { };
  };

  config = lib.mkIf config.services.ivanti-secure-access.enable {
    assertions = [
      {
        assertion = config.networking.networkmanager.enable;
        message = "services.ivanti-secure-access requires networking.networkmanager.enable";
      }
    ];

    services.dbus.packages = [ cfg.package ];

    systemd.tmpfiles.rules = [
      "d /opt 0755 root root -"
      "L+ /opt/ip - - - - ${lib.getBin pkgs.iproute2}/bin/ip"
      "L+ /opt/nmcli - - - - ${lib.getBin config.networking.networkmanager.package}/bin/nmcli"
      "L+ /opt/dmidecode - - - - ${lib.getExe pkgs.dmidecode}"
      "L+ /opt/gio - - - - ${lib.getBin pkgs.glib}/bin/gio"
      "d /opt/pulsesecure 0755 root root -"
      "d /opt/pulsesecure/lib 0755 root root -"
      "d /opt/pulsesecure/lib/JUNS 0755 root root -"
      "d /var/lib/pulsesecure 0755 root root -"
      "d /var/lib/pulsesecure/pulse 0755 root root -"
      "d /var/lib/pulsesecure/JUNS 0755 root root -"
      "d /var/lib/pulsesecure/lib 0755 root root -"
      "d /var/lib/pulsesecure/lib/dsOpenSSL 0755 root root -"
      "d /var/lib/pulsesecure/tmp_cef 0755 root root -"
      "d /var/log/pulsesecure 0755 root root -"
      "d /var/log/pulsesecure/logging 0755 root root -"
    ];

    systemd.services.pulsesecure = {
      description = "Ivanti Secure Access Service";
      after = [ "network.target" ];
      preStart = ''
        mkdir -p /opt/pulsesecure/lib/JUNS /var/lib/pulsesecure/JUNS /var/lib/pulsesecure/tmp_cef

        rm -rf /opt/pulsesecure/bin /opt/pulsesecure/resource
        ln -s ${cfg.package}/opt/pulsesecure/bin /opt/pulsesecure/bin
        ln -s ${cfg.package}/opt/pulsesecure/resource /opt/pulsesecure/resource

        for entry in ${cfg.package}/opt/pulsesecure/lib/*; do
          name="''${entry##*/}"
          if [ "$name" = JUNS ] || [ "$name" = dsOpenSSL ]; then
            continue
          fi
          rm -rf "/opt/pulsesecure/lib/$name"
          ln -s "$entry" "/opt/pulsesecure/lib/$name"
        done

        mkdir -p /var/lib/pulsesecure/lib/dsOpenSSL
        for entry in ${cfg.package}/opt/pulsesecure/lib/dsOpenSSL/*; do
          name="''${entry##*/}"
          if [ ! -e "/var/lib/pulsesecure/lib/dsOpenSSL/$name" ]; then
            cp -a "$entry" /var/lib/pulsesecure/lib/dsOpenSSL/
          fi
        done
        chmod -R u+rwX /var/lib/pulsesecure/lib/dsOpenSSL
        rm -rf /opt/pulsesecure/lib/dsOpenSSL
        ln -s /var/lib/pulsesecure/lib/dsOpenSSL /opt/pulsesecure/lib/dsOpenSSL

        for entry in ${cfg.package}/opt/pulsesecure/lib/JUNS/*; do
          name="''${entry##*/}"
          rm -rf "/opt/pulsesecure/lib/JUNS/$name"
          ln -s "$entry" "/opt/pulsesecure/lib/JUNS/$name"
        done

        recovery=/opt/pulsesecure/lib/JUNS/accessRecovery.ini
        state=/var/lib/pulsesecure/JUNS/accessRecovery.ini
        if [ -e "$recovery" ] && [ ! -L "$recovery" ]; then
          if [ ! -e "$state" ]; then
            mv "$recovery" "$state"
          fi
          if [ ! -e "$recovery" ] && [ ! -L "$recovery" ]; then
            ln -s "$state" "$recovery"
          fi
        elif [ ! -e "$recovery" ] && [ ! -L "$recovery" ]; then
          ln -s "$state" "$recovery"
        fi

        rm -rf /opt/pulsesecure/tmp_cef
        ln -s /var/lib/pulsesecure/tmp_cef /opt/pulsesecure/tmp_cef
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
        ExecStart = "${cfg.package}/opt/pulsesecure/bin/startup.sh start";
        TimeoutStopSec = 10;
      };
    };

    systemd.services.pulsesecure-idle-stop = {
      description = "Stop Ivanti Secure Access Service when idle";
      path = [
        pkgs.procps
        pkgs.iproute2
        config.systemd.package
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = idleStop;
      };
    };

    systemd.timers.pulsesecure-idle-stop = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "1min";
        OnUnitActiveSec = "30s";
        AccuracySec = "5s";
      };
    };

    environment.systemPackages = [ cfg.package ];
  };
}
