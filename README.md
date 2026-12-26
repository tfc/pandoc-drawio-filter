# pandoc-drawio-filter

This repository contains the python package `pandoc-drawio-filter` with the tool
`pandoc-drawio`, which helps [`pandoc`](https://pandoc.org/) convert `.drawio`
files to PDF before embedding them when referenced as images in markdown.

## Usage

With [`nix`](https://nixos.org), everything but TeX comes along:

```sh
nix shell github:tfc/pandoc-drawio-filter nixpkgs#pandoc
```

Without `nix`, install the python package:

```sh
pipx install git+https://github.com/tfc/pandoc-drawio-filter
```

and make sure that you have the following command line tools in your `PATH`
environment:

- [`drawio`](https://github.com/jgraph/drawio-desktop)
- (plus the usual tools that you use with `pandoc`, like TeX etc.)
- `xvfb` if you intend to run this in some container that has no X service

Write markdown documents as usual, with drawio images like this:

```

![my pretty drawio image](my-image.drawio)

```

Then, run pandoc like this:

```sh
pandoc -F pandoc-drawio my-document.md -o my-document.pdf
```

## Development

```sh
nix develop      # shell with all dependencies, also available via direnv
pytest           # run the unit tests
ruff check       # lint
ty check         # type check
nix fmt          # format and lint everything
nix flake check  # everything that the CI checks
```

On Linux, `nix flake check` also builds the [example document](./example) with
the real `drawio`.
