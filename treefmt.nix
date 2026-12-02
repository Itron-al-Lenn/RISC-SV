{ pkgs, ... }:
{
  projectRootFile = "flake.nix";

  programs = {
    nixfmt.enable = true;
    ruff-format.enable = true;
    just.enable = true;
  };

  # treefmt-nix has no SystemVerilog formatter; use Verible's.
  settings.formatter.verible = {
    command = "${pkgs.verible}/bin/verible-verilog-format";
    options = [ "--inplace" ];
    includes = [
      "*.sv"
      "*.svh"
      "*.v"
      "*.vh"
    ];
  };

  # The Quartus project (including its diverged src/ copies and IP wrappers)
  # is maintained by Quartus; don't reformat it.
  settings.global.excludes = [ ".quartus/**" ];
}
