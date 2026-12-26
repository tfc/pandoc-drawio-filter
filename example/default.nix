{
  runCommand,
  pandoc,
  pandoc-drawio-filter,
  texliveSmall,
}:

runCommand "example.pdf"
  {
    nativeBuildInputs = [
      pandoc
      pandoc-drawio-filter
      texliveSmall
    ];
  }
  # pandoc only warns when it cannot find an image, so a failed conversion would go unnoticed.
  ''
    cp ${./.}/* .
    pandoc --fail-if-warnings -F pandoc-drawio example.md -o $out
  ''
