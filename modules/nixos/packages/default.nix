{ pkgs, ... }:

{
  cider = import ./cider { inherit pkgs; };
  helium-browser = import ./helium-browser.nix {
    inherit (pkgs) lib fetchurl appimageTools;
  };
}
