{ pkgs }:
let
  vars = [
    "LD_LIBRARY_PATH"
    "GBM_BACKENDS_PATH"
    "LIBGL_DRIVERS_PATH"
    "__EGL_VENDOR_LIBRARY_FILENAMES"
    "LIBVA_DRIVERS_PATH"
  ];
  package = pkgs.writeShellApplication {
    name = "without-nixgl";
    text = ''
      unset ${pkgs.lib.concatStringsSep " " vars}
      exec -- "$@"
    '';
  };
  unsetFlags = pkgs.lib.concatMapStringsSep " " (var: "--unset ${var}") vars;
  wrap =
    pkg:
    pkgs.symlinkJoin {
      name = "${pkg.name}-without-nixgl";
      paths = [ pkg ];
      nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
      postBuild = ''
        for bin in "$out/bin/"*; do
          wrapProgram "$bin" ${unsetFlags}
        done
      '';
    };
in
{
  inherit package vars wrap;
}
