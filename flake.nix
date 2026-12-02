{
  description = "Simple RISC-V implementation in SystemVerilog";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      treefmt = forAllSystems (pkgs: treefmt-nix.lib.evalModule pkgs ./treefmt.nix);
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
              pkgs.slang-server
              python
              pkgs.uv
              pkgs.just
              treefmt.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper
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

      formatter = forAllSystems (pkgs: treefmt.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper);

      checks = forAllSystems (pkgs: {
        formatting = treefmt.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      });
    };
}
