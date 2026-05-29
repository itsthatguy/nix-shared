{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
{
  imports = [ ./test.nix ];

  nix-shared.claude-git.enable = true;
}
