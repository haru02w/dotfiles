{
  perSystem.nixvim.module.plugins = {
    treesitter = {
      enable = true;
      highlight.enable = true;
      indent.enable = true;
      folding.enable = true;
    };
    treesitter-textobjects.enable = true;
  };
}
