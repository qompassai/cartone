# cartone — estate MCP server — reproducible builds via Nix flake.
#
# - `nix build`        -> sandboxed package build (crane; no network at
#                         build time, all inputs pinned in flake.lock)
# - `nix flake check`  -> the package build (its check phase runs the test
#                         suite where doCheck is set)
# - `nix develop`      -> dev shell with the pinned toolchain and the
#                         native inputs the build needs
#
# Estate pins: nixpkgs and crane are pinned to the same revisions across
# the estate (proven by phlow's flake.lock, 2026-12-02) so builds are
# comparable repo to repo. Cargo remains the fast dev loop on the host.
{
  description = "cartone — estate MCP server";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";
    crane.url = "github:ipetkov/crane/73b980519cefc727a5f6cc8e5c0947a2f9be6edd";
  };

  outputs = { self, nixpkgs, crane }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # No rust-toolchain.toml in this repo: the pinned nixpkgs toolchain
      # is the toolchain of record (pinned by flake.lock like all inputs).
      craneLib = crane.mkLib pkgs;

      commonArgs = {
        src = craneLib.cleanCargoSource ./.;
        strictDeps = true;
        doCheck = false;
          # Tests do not run in the sandbox: 2 lifecycle tests hardcode /bin/true and /bin/sleep by absolute path; the Nix sandbox has no FHS /bin, so they cannot pass hermetically. The other 24 tests are compile-verified here; the full suite runs on the host via cargo.
          # They run on the host via cargo; `nix build` compiles only.
        nativeBuildInputs = [
          pkgs.pkg-config
        ];
        buildInputs = [ ];
      };

      cargoArtifacts = craneLib.buildDepsOnly commonArgs;

      package = craneLib.buildPackage (commonArgs // {
        inherit cargoArtifacts;
      });
    in
    {
      packages.${system}.default = package;

      checks.${system}.default = package;

      devShells.${system}.default = craneLib.devShell {
        checks = self.checks.${system};
        packages = with pkgs; [ ];
        shellHook = ''
          export NIX_FLAKE_DEVSHELL=1
        '';
      };
    };
}
