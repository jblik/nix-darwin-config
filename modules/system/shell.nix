{
  ...
}:
{
  environment = {
    systemPath = [
      "/opt/homebrew/bin"
      # careful with spaces!
    ];

    variables = {
      EDITOR = "nvim";
      OLLAMA_NO_CLOUD = "true";
      DOTNET_CLI_TELEMETRY_OPTOUT = "true";
    };
  };

  # oh-my-zsh and powerlevel10k from home-manager already run compinit and set the prompt
  programs.zsh = {
    enableGlobalCompInit = false;
    promptInit = "";
  };
}
