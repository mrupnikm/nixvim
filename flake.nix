{
  description = "mrupnikm nixvim configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixvim.url = "github:nix-community/nixvim/nixos-26.05";
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      nixvim,
      ...
    }:
    let
      system = "x86_64-linux";

      # fzf in nixos-26.05 is 0.72.0, but the nushell integration needs >= 0.73.0.
      # Source fzf from unstable here so consumers get a new enough fzf by
      # importing this flake, instead of overriding it in their own config.
      fzfOverlay = _final: prev: {
        fzf = nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system}.fzf;
      };

      pkgs = import nixpkgs {
        inherit system;
        overlays = [ fzfOverlay ];
        config.allowUnfreePredicate =
          pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "cmp-emoji" ];
      };
      config = import ./config;

      nvim = nixvim.legacyPackages.${system}.makeNixvimWithModule {
        inherit pkgs;
        module = config;
      };
    in
    {
      # Apply this in the consuming profile so `pkgs.fzf` satisfies the
      # >= 0.73.0 nushell assertion:
      #   nixpkgs.overlays = [ inputs.nixvim.overlays.fzf ];
      overlays = {
        default = fzfOverlay;
        fzf = fzfOverlay;
      };

      packages.${system} = {
        default = nvim;
        # Escape hatch for consumers that would rather pick the package up
        # directly than apply the overlay.
        fzf = pkgs.fzf;
      };
    };
}
