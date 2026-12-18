#!/bin/sh
# Build resume.pdf locally with Docker, using the same TeX Live image as CI.
# Usage: ./scripts/build.sh [--preview]   (--preview also renders assets/preview.png)
set -eu

cd "$(dirname "$0")/.."
root=$(pwd -W 2>/dev/null || pwd)  # pwd -W gives a Windows path under Git Bash
export MSYS_NO_PATHCONV=1

docker run --rm -e SOURCE_DATE_EPOCH -e FORCE_SOURCE_DATE -v "$root:/work" -w /work texlive/texlive:latest sh -ec '
  latexmk -pdf -interaction=nonstopmode -halt-on-error resume.tex >/dev/null || { tail -40 resume.log; exit 1; }
  pages=$(sed -n "s/^Output written on resume.pdf (\([0-9]*\) page.*/\1/p" resume.log)
  latexmk -c -pdf resume.tex >/dev/null
  echo "resume.pdf: $pages page(s)"
  [ "$pages" = 1 ] || { echo "ERROR: resume must be one page" >&2; exit 1; }
'

if [ "${1:-}" = --preview ]; then
  docker run --rm -v "$root:/work" -w /work alpine:3.20 sh -ec '
    apk add -q poppler-utils >/dev/null
    pdftoppm -hide-annotations -png -r 110 -singlefile resume.pdf assets/preview
  '
  echo "assets/preview.png updated"
fi
