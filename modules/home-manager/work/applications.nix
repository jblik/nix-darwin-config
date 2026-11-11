{
  pkgs,
  pkgs-unstable,
  ...
}:
{
  home.packages = [
    pkgs._1password-cli
    pkgs.azure-cli
    pkgs.bruno # foss postman
    pkgs-unstable.claude-code # anthropic code tool
    pkgs.openvpn
  ];

  targets.darwin.defaults = {
    "com.microsoft.autoupdate2".HowToCheck = "Manual";
    "com.microsoft.errorreporting" = {
      IsMerAutoSendEnabled = false;
      IsAttachFilesEnabled = false;
    };
  };
}
