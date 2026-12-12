{
  lib,
  pkgs,
  updateHomebrew,
  ...
}:
let
  mas = lib.getExe pkgs.mas;
  masApps = {
    "1Password for Safari" = 1569813296;
    "Actions" = 1586435171;
    "NordVPN" = 905953485;
    "Tailscale" = 1475387142;
    "uBlock Origin Lite" = 6745342698;
  };
  masAppIds = lib.concatStringsSep " " (map toString (builtins.attrValues masApps));
in
{
  config = {
    homebrew = {
      enable = true;
      onActivation = {
        cleanup = "zap";
        extraFlags = [
          "--force"
          "--verbose"
        ];
      }
      // lib.optionalAttrs updateHomebrew {
        autoUpdate = true;
        upgrade = true;
      };
      brews = [
        "michaeldhopkins/tap/jjpr"
      ];
      taps = [ ];
      casks = [
        "docker-desktop"
        "ghostty"
        "jagex"
        "karabiner-elements"
	"monitorcontrol"
        "sublime-text"
        "homerow"
        "wifiman"
      ];
    };

    # Managed here instead of homebrew.masApps because brew bundle runs via sudo -u primaryUser,
    # which breaks mas when another user runs darwin-rebuild in their own GUI session (and mas 7+ requires root).
    system.activationScripts.postActivation.text = ''
      # Activation runs under env -i, so SUDO_UID and SUDO_GID (required by mas 7+) are unset; taking them from the
      # console owner makes mas act for whichever user is logged in, keeping this multi-user as well.
      SUDO_UID="$(/usr/bin/stat -f %u /dev/console)"
      SUDO_GID="$(/usr/bin/id -g "$SUDO_UID")"
      export SUDO_UID SUDO_GID
      installed_mas_apps="$(${mas} list | awk '{print $1}')"
      for id in ${masAppIds}; do
        if ! grep -qx "$id" <<< "$installed_mas_apps"; then
          echo "Installing Mac App Store app $id..."
          ${mas} install "$id" || ${mas} get "$id"
        fi
      done
    ''
    + lib.optionalString updateHomebrew ''
      echo "Upgrading Mac App Store apps (mas upgrade)..."
      ${mas} upgrade
    '';
  };
}
