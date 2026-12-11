# pinentry that exits after `seconds`. rbw starts pinentry with `--timeout 0`,
# so a prompt whose terminal was closed never exits and spins a CPU core.
# Pick the flavor with `.override { pinentryPackage = pkgs.pinentry-qt; }`.
{
  perSystem =
    { pkgs, ... }:
    {
      packages.pinentry-timeout = pkgs.callPackage (
        {
          lib,
          writeShellApplication,
          coreutils,
          pinentry-curses,
          pinentryPackage ? pinentry-curses,
          seconds ? 120,
        }:
        writeShellApplication {
          name = "pinentry";
          runtimeInputs = [ coreutils ];
          text = ''
            exec timeout ${toString seconds} ${lib.getExe pinentryPackage} "$@"
          '';
        }
      ) { };
    };
}
