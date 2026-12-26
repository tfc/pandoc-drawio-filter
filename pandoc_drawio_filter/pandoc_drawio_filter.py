"""
Pandoc filter to process *.drawio images to PDFs.
Needs drawio.
"""

import os
import subprocess
import sys
from typing import Any

from pandocfilters import Image, toJSONFilter


def modification_time(path: str) -> float:
    try:
        return os.path.getmtime(path)
    except OSError:
        return -1


def drawio(
    key: str, value: Any, format_: str, _: dict[str, Any]
) -> dict[str, Any] | None:
    if key == "Image":
        attrs, alt, [src, title] = value
        src_basename, src_extension = os.path.splitext(src)
        if src_extension == ".drawio":
            pdf_name = f"{src_basename}.pdf"
            if modification_time(pdf_name) < modification_time(src):
                cmd_line = [
                    "drawio",
                    "--crop",
                    "-f",
                    "pdf",
                    "-x",
                    src,
                    "-o",
                    pdf_name,
                ]
                print("Running", *cmd_line, file=sys.stderr)
                subprocess.call(cmd_line, stdout=sys.stderr.fileno())

            return Image(attrs, alt, [pdf_name, title])

    return None


def main() -> None:
    toJSONFilter(drawio)


if __name__ == "__main__":
    main()
