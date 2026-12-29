# Forgejo Actions runner on the host: jobs run in podman containers on megaware and
# reach Forgejo (forgejo.nix) over the tailnet.
# Jobs can reach the rootful podman socket, so they are as trusted as the people who
# can push workflows (every Forgejo user). Container storage is dataset
# DATA/services/containers (/var/lib/containers), the runner state and cache is
# DATA/services/forgejo-runner (/var/lib/private/forgejo-runner): nothing on rpool.
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      secret = config.sops.secrets.forgejo-runner-secret.path;
    in
    {
      # Shared secret (40 hex): Forgejo registers the runner with it on every start
      # (forgejo.nix), and the runner's UUID is derived from it.
      sops.secrets.forgejo-runner-secret = {
        owner = "forgejo";
        restartUnits = [
          "container@forgejo.service"
          "forgejo-runner-megaware.service"
        ];
      };

      virtualisation.podman = {
        enable = true;
        defaultNetwork.settings.dns_enabled = true;
        autoPrune.enable = true;
      };

      services.forgejo-runner.instances.megaware = {
        enable = true;
        settings = {
          runner = {
            labels = [
              "docker:docker://node:22-bookworm"
              "ubuntu-latest:docker://node:22-bookworm"
            ];
            # One job at a time: megaware also runs Immich ML and the other services.
            capacity = 1;
          };
          # The module adds the podman group but leaves the Docker default socket.
          container.docker_host = "unix:///run/podman/podman.sock";
          server.connections.default = {
            url = "https://forgejo.tail1edc7.ts.net";
            uuid = "32623062-3935-3833-3237-333237643531";
          };
        };
        secrets.server.connections.default.token_url = secret;
      };
      systemd.services.forgejo-runner-megaware = {
        after = [ "container@forgejo.service" ];
        wants = [ "container@forgejo.service" ];
      };
    };
}
