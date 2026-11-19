{
  pkgs,
  pkgs-unstable,
  ...
}:
let
  dotnet = import ./dotnet.nix {
    buildDotnetGlobalTool = pkgs.buildDotnetGlobalTool;
    dotnetCorePackages = pkgs.dotnetCorePackages;
    lib = pkgs.lib;

  };
  starwars-jetbrains-mono = pkgs.callPackage ../fonts/starwars-jetbrains-mono.nix { };

  # todo when fixed upstream remove
  toolbox = pkgs-unstable.jetbrains-toolbox.overrideAttrs (
    finalAttrs: _: {
      src = pkgs-unstable.fetchurl {
        url = "https://download.jetbrains.com/toolbox/jetbrains-toolbox-${finalAttrs.version}-arm64.dmg";
        hash = "sha256-vU7XgWa7m6q50hGwCkn8hlwYen7wKyggB/BNiJpj+m0=";
      };
    }
  );
in
{
  nixpkgs.config.allowUnfree = true;

  environment.variables.DOTNET_ROOT = "${dotnet.sdk}/share/dotnet";

  fonts.packages = with pkgs; [
    starwars-jetbrains-mono
    sketchybar-app-font
  ];

  # https://search.nixos.org/packages
  environment.systemPackages =
    with pkgs;
    [
      ansible # configuration management tool
      buf # protobuf
      container
      dotnet.fallout # for packaging dotnet projects
      dotnet.sdk # dotnet sdk
      duti # tool to set default apps
      fastfetch # neofetch like
      fluxcd # gitops tool
      forgejo-cli
      forgejo-runner
      fzf # fuzzy finder
      git-lfs
      inetutils # gnu network utils
      toolbox # todo when fixed upstream replace with jetbrains-toolbox
      jjui # ui for jj
      jujutsu # vcs
      kubectl # kubernetes cli
      kubectx # kubernetes context tool
      kubernetes-helm # package manager for kubernetes
      mas # Mac App Store command-line interface
      nmap # network discovery tool
      nodejs_26 # node
      opentofu # open source fork of terraform
      postgresql # just use postgres
      playball # baseball scoreboard tui
      ripgrep # faster grep
      sops # nix sealed secrets
      spotify # music
      tailwindcss # css framework
      tmux # terminal multiplexer
      (watchman.override {
        edencommon = pkgs.edencommon.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            (pkgs.path + "/pkgs/by-name/ed/edencommon/increase-test-discovery-timeout.patch")
          ];
        });
      })
      zsh-powerlevel10k # zsh theme
    ]
    ++ (with pkgs-unstable; [
      docker # docker
      helmfile # additional helm utils
      k9s # kubernetes cluster manager
      terraform # tool for building, changing, and versioning infrastructure
      vault # hcp tool for managing secrets
      velero # kubernetes cluster restore tool
    ]);
}
