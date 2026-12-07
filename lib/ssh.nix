{
  lib,
  pkgs,
  config,
  ...
}:
{
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
  };

  systemd.services.reverse-ssh = {
    description = "Persistent reverse SSH tunnel";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    environment.AUTOSSH_GATETIME = "0";

    serviceConfig = {
      ExecStart = pkgs.writeShellScript "reverse-ssh" ''
        REMOTE_ADDRESS="$(cat ${config.sops.secrets.remote-server-address.path})"

        exec ${pkgs.autossh}/bin/autossh \
          -M 0 -N -T \
          -o ServerAliveInterval=30 \
          -o ServerAliveCountMax=3 \
          -o ExitOnForwardFailure=yes \
          -o BatchMode=yes \
          -i /root/.ssh/reverse-tunnel \
          -R 127.0.0.1:2222:localhost:22 \
          "root@$REMOTE_ADDRESS"
      '';

      Restart = "always";
      RestartSec = 5;
    };
  };
}
