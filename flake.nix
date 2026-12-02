{
  description = "Simple RISC-V implementation in SystemVerilog";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          riscv = pkgs.pkgsCross.riscv32-embedded.buildPackages;
          python = pkgs.python313;
        in
        {
          default = pkgs.mkShell {
            packages = [
              riscv.gcc
              riscv.binutils
              pkgs.iverilog
              pkgs.gtkwave
              python
              pkgs.uv
              pkgs.just
              pkgs.gnumake # test/bootloader/Makefile
            ];

            env = {
              UV_PYTHON = python.interpreter;
              UV_PYTHON_DOWNLOADS = "never";
            };

            shellHook = ''
              unset PYTHONPATH
              uv sync --quiet
              source .venv/bin/activate
            '';
          };
        }
      );

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
