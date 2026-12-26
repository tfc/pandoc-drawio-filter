{
  lib,
  stdenv,
  callPackage,
  python3Packages,
  drawio,
  drawio-headless,
  ruff,
  runCommand,
  ty,
}:

let
  inherit (lib.importTOML ./pyproject.toml) project;

  # drawio-headless wraps drawio in Xvfb, which only makes sense on Linux.
  drawioCli = if stdenv.hostPlatform.isLinux then drawio-headless else drawio;
in

python3Packages.buildPythonApplication (finalAttrs: {
  pname = project.name;
  inherit (project) version;
  pyproject = true;

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./LICENSE
      ./README.md
      ./pandoc_drawio_filter
      ./pyproject.toml
      ./tests
    ];
  };

  build-system = [ python3Packages.setuptools ];

  dependencies = [ python3Packages.pandocfilters ];

  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ drawioCli ])
  ];

  nativeCheckInputs = [ python3Packages.pytestCheckHook ];

  passthru.tests = {
    example = callPackage ./example {
      pandoc-drawio-filter = finalAttrs.finalPackage;
    };

    ruff = runCommand "${project.name}-ruff" { nativeBuildInputs = [ ruff ]; } ''
      ruff check --no-cache ${finalAttrs.src}
      ruff format --check --no-cache ${finalAttrs.src}
      touch $out
    '';

    ty =
      let
        pythonEnv = python3Packages.python.withPackages (ps: [
          ps.pandocfilters
          ps.pytest
        ]);
      in
      runCommand "${project.name}-ty" { nativeBuildInputs = [ ty ]; } ''
        ty check --project ${finalAttrs.src} --python ${pythonEnv} --error-on-warning
        touch $out
      '';
  };

  meta = {
    inherit (project) description;
    homepage = project.urls.Homepage;
    license = lib.licenses.mit;
    mainProgram = "pandoc-drawio";
    inherit (drawio.meta) platforms;
  };
})
