{
  description = "kubespace";

  # Inputs are tack pins (.tack/pins.toml); `tack update` moves them.
  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; };
      inherit (inputs) nixpkgs flake-utils kranix;
      kn = kranix.lib;
      common = pkgs: {
        inherit pkgs;
        root = ./.;
        pname = "kubespace";
        version = "0.0.1";
        vendorHash = "sha256-Fl0Wo/KBtuQCGwEpcKk6DV54MHjJ4BcWQb6HgfZqe0U=";
        # go.dev's newest Go; nixpkgs lags it.
        goSource = inputs.go;
      };
    in
    {
      overlays.default = final: _: { kubespace = kn.goBuild (common final); };
    }
    # eachDefaultSystem still lists x86_64-darwin, which nixpkgs 26.11 dropped:
    # evaluating any output for it throws.
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ] (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };
        common' = common pkgs;
        tools = kn.goDevTools common';
      in
      {
        packages.default = pkgs.kubespace;

        formatter = kn.formatter common';

        checks = {
          build = pkgs.kubespace;
          gotest = kn.goTest common';
          golangci-lint = kn.goLint common';
          formatting = kn.goFormat common';
        };

        devShells.default = pkgs.mkShell {
          packages = [
            tools.go
            tools.gopls
            tools.gotools
            tools.golangci-lint
            pkgs.gotestsum
          ];
        };
      }
    );
}
