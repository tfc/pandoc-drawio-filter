{
  description = "Pandoc filter that converts *.drawio images to PDF";

  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      pandoc-drawio-filter = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.pandoc-drawio-filter;
    }) inputs.nixpkgs.legacyPackages;

    checks = builtins.mapAttrs (
      system: pkgs:
      let
        inherit (inputs.self.packages.${system}) pandoc-drawio-filter;
      in
      {
        inherit pandoc-drawio-filter;
        inherit (pandoc-drawio-filter.tests) ruff ty;
        formatting = inputs.self.formatter.${system}.check inputs.self;
      }
      # On macOS, drawio needs a GUI session, which the build sandbox does not have.
      // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        inherit (pandoc-drawio-filter.tests) example;
      }
    ) inputs.nixpkgs.legacyPackages;

    formatter = builtins.mapAttrs (
      _: pkgs:
      let
        inherit (pkgs) lib;
      in
      pkgs.treefmt.withConfig {
        settings = {
          tree-root-file = "flake.nix";
          on-unmatched = "info";
          formatter = {
            nixfmt = {
              command = lib.getExe pkgs.nixfmt;
              includes = [ "*.nix" ];
            };
            statix = {
              command = lib.getExe pkgs.statix;
              options = [ "fix" ];
              no-positional-arg-support = true;
              includes = [ "*.nix" ];
            };
            deadnix = {
              command = lib.getExe pkgs.deadnix;
              options = [ "--edit" ];
              includes = [ "*.nix" ];
            };
            ruff-check = {
              command = lib.getExe pkgs.ruff;
              options = [
                "check"
                "--fix"
                "--no-cache"
              ];
              includes = [ "*.py" ];
              priority = 1;
            };
            # After ruff-check, whose fixes may need reformatting.
            ruff-format = {
              command = lib.getExe pkgs.ruff;
              options = [
                "format"
                "--no-cache"
              ];
              includes = [ "*.py" ];
              priority = 2;
            };
            taplo = {
              command = lib.getExe pkgs.taplo;
              options = [ "format" ];
              includes = [ "*.toml" ];
            };
            prettier = {
              command = lib.getExe pkgs.prettier;
              options = [ "--write" ];
              includes = [
                "*.md"
                "*.yaml"
                "*.yml"
              ];
            };
            actionlint = {
              command = lib.getExe pkgs.actionlint;
              includes = [ ".github/workflows/*.yml" ];
            };
            shfmt = {
              command = lib.getExe pkgs.shfmt;
              options = [
                "-w"
                "-i"
                "2"
                "-s"
              ];
              includes = [ "*.envrc" ];
            };
          };
        };
      }
    ) inputs.nixpkgs.legacyPackages;

    devShells = builtins.mapAttrs (system: pkgs: {
      default = pkgs.mkShell {
        inputsFrom = [ inputs.self.packages.${system}.default ];
        packages = [
          pkgs.pandoc
          pkgs.ruff
          pkgs.ty
          inputs.self.formatter.${system}
        ];
      };
    }) inputs.nixpkgs.legacyPackages;
  };
}
