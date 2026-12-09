# I need fonts for the NeurIPS template: Times New Roman + Nimbus Roman.
{ pkgs ? import <nixpkgs> {} }:

let
  # Nimbus Roman
  urw-base35 = pkgs.fetchFromGitHub {
    owner = "ArtifexSoftware";
    repo = "urw-base35-fonts";
    rev = "20200910";
    hash = "sha256-YQl5IDtodcbTV3D6vtJi7CwxVtHHl58fG6qCAoSaP4U=";
  };
in
pkgs.mkShell {
  packages = with pkgs; [
    typst
    corefonts   # Times New Roman
  ];

  TYPST_FONT_PATHS = pkgs.lib.concatStringsSep ":" [
    "/usr/share/fonts"
    "/usr/local/share/fonts"
    "${pkgs.corefonts}/share/fonts"
    "${urw-base35}/fonts"
  ];
}
