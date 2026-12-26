import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

from pandoc_drawio_filter import pandoc_drawio_filter

ATTRS = ["", [], []]
ALT = [{"t": "Str", "c": "alt"}]

# Stands in for drawio: logs its arguments, chats on stdout like the real one,
# and writes the file given after `-o` (always the last argument).
FAKE_DRAWIO = """#!/bin/sh
echo "$@" >> drawio.log
echo "converting"
for output; do :; done
echo rendered > "$output"
"""


@pytest.fixture
def workdir(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    fake_drawio = bin_dir / "drawio"
    fake_drawio.write_text(FAKE_DRAWIO)
    fake_drawio.chmod(0o755)
    monkeypatch.setenv("PATH", f"{bin_dir}{os.pathsep}{os.environ['PATH']}")

    work = tmp_path / "work"
    work.mkdir()
    monkeypatch.chdir(work)
    return work


def write_with_mtime(path: Path, content: str, mtime: int) -> None:
    path.write_text(content)
    os.utime(path, (mtime, mtime))


def image(src: str) -> dict[str, Any]:
    return {"t": "Image", "c": [ATTRS, ALT, [src, "title"]]}


def run_filter(src: str) -> dict[str, Any] | None:
    return pandoc_drawio_filter.drawio("Image", image(src)["c"], "latex", {})


def test_converts_drawio_image(workdir: Path) -> None:
    (workdir / "my image.drawio").write_text("source")

    assert run_filter("my image.drawio") == image("my image.pdf")
    assert (workdir / "my image.pdf").read_text() == "rendered\n"
    assert (workdir / "drawio.log").read_text() == (
        "--crop -f pdf -x my image.drawio -o my image.pdf\n"
    )


def test_keeps_up_to_date_pdf(workdir: Path) -> None:
    write_with_mtime(workdir / "image.drawio", "source", 1000)
    write_with_mtime(workdir / "image.pdf", "existing", 2000)

    assert run_filter("image.drawio") == image("image.pdf")
    assert (workdir / "image.pdf").read_text() == "existing"


def test_rerenders_outdated_pdf(workdir: Path) -> None:
    write_with_mtime(workdir / "image.pdf", "outdated", 1000)
    write_with_mtime(workdir / "image.drawio", "source", 2000)

    assert run_filter("image.drawio") == image("image.pdf")
    assert (workdir / "image.pdf").read_text() == "rendered\n"


def test_ignores_other_images(workdir: Path) -> None:
    (workdir / "image.png").write_text("source")

    assert run_filter("image.png") is None
    assert not (workdir / "drawio.log").exists()


def test_ignores_other_elements() -> None:
    assert pandoc_drawio_filter.drawio("Str", "a.drawio", "latex", {}) is None


def test_filters_document_and_keeps_stdout_clean(workdir: Path) -> None:
    (workdir / "image.drawio").write_text("source")

    def document(src: str) -> dict[str, Any]:
        return {
            "pandoc-api-version": [1, 23],
            "meta": {},
            "blocks": [{"t": "Para", "c": [image(src), image("photo.png")]}],
        }

    result = subprocess.run(
        [sys.executable, pandoc_drawio_filter.__file__, "latex"],
        input=json.dumps(document("image.drawio")),
        capture_output=True,
        text=True,
        check=True,
    )

    # pandoc parses stdout, so what drawio prints must end up on stderr.
    assert json.loads(result.stdout) == document("image.pdf")
    assert "converting" in result.stderr
