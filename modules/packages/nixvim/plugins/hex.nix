{
  perSystem =
    { ... }:
    {
      nixvim.module = {
        plugins.hex = {
          enable = true;
          lazyLoad.settings.cmd = [
            "HexDump"
            "HexAssemble"
            "HexToggle"
          ];
        };

        dependencies.xxd.enable = true;
      };
    };
}
