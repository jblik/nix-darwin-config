{
  pkgs,
  lib,
  user,
  ...
}:
let
  flakePath = "/etc/nix-darwin";
in
{
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
    };

    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    shellAliases = {
      ".." = "cd ..";
      "..." = "cd ../..";
      e = "$EDITOR";
      k = "kubectl";
      ktx = "kubectx";
      kns = "kubens";
      tf = "terraform";
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
      nix-rebuild = "sudo darwin-rebuild switch";
    };

    siteFunctions = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      nix-update = ''
        sudo -v
        nix flake update --flake ${flakePath} || return 1

        if [[ -n "$(jj -R ${flakePath} diff --name-only 'root:"flake.lock"')" ]]; then
          jj -R ${flakePath} ci -m "chore: update flake.lock" 'root:"flake.lock"' || return 1
        fi

        sudo darwin-rebuild switch --flake ${flakePath}#brew-update
      '';
      nix-update-gc = ''
        local days="''${1:-30}"
        nix-update
        nix-gc "''${days}"
      '';
      nix-gc = ''
        local days="''${1:-30}"
        echo "removing generations older than ''${days}d..."
        sudo nix-collect-garbage --delete-older-than "''${days}d"
        echo "optimizing Nix store..."
        nix-store --optimise
      '';
      fzidea = ''
        local dir
        dir=$(find ~ \( -name node_modules -o -name Library -o -name .cache \) -prune -o -type d -name .git -print -prune | sed -u 's|/\.git$||' | fzf --query "''${1:-}" --select-1 --exit-0) && idea "$dir"
      '';
      fzrider = ''
        local file
        file=$(find ~ \( -name node_modules -o -name Library -o -name .cache \) -prune -o -type f \( -name "*.sln" -o -name "*.slnx" \) -print | fzf --query "''${1:-}" --select-1 --exit-0) && rider "$file"
      '';
    };

    initContent = lib.mkMerge [
      (lib.mkOrder 450 (
        lib.optionalString (!pkgs.stdenv.hostPlatform.isDarwin) ''
          # Load before Powerlevel10k (matching macOS Ghostty's ZDOTDIR hook) so
          # ghostty-integration does not patch p10k's PS1 parameter expansions.
          if [[ $TERM == xterm-ghostty ]]; then
            GHOSTTY_SHELL_FEATURES=no-cursor source ${pkgs.ghostty.shell_integration}/zsh/ghostty-integration
          fi
        ''
      ))
      (lib.mkBefore ''
        # Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
        # Initialization code that may require console input (password prompts, [y/n]
        # confirmations, etc.) must go above this block; everything else may go below.
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi

        # this loads in the .p10k.zsh configuration from this repo, 
        # maybe think about just configuring it when you set up a new machine
        [[ ! -f ~/.config/p10k/.p10k.zsh ]] || source ~/.config/p10k/.p10k.zsh
      '')
      (lib.mkIf (user.profile == "work") ''
        _corellia_zsh_complete(){
            local completions=("$(corellia :complete "$words")")
            reply=( "''${(ps:\n:)completions}" )
        }
        compctl -K _corellia_zsh_complete corellia
      '')
    ];
  };
}
