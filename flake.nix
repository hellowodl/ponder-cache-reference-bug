{
  description = "Development environment for the Ponder cache reproduction";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
    in
    {
      nixosModules.default = { pkgs, ... }: {
        programs.direnv = {
          enable = true;
          nix-direnv.enable = true;
        };

        environment.systemPackages = with pkgs; [
          bun
          nodejs_26
          jq
          foundry # Ethereum toolkit: forge, cast, anvil, and chisel
        ];
      };

      nixosModules.ethereum-dev = self.nixosModules.default;

      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              bun
              nodejs_26
              jq
              foundry
            ];
          };
        });
    };
}
