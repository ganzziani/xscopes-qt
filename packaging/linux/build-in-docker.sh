#!/bin/bash
# Builds the Linux packages in the Ubuntu 22.04 container (Dockerfile here), on a Linux or macOS
# host with Docker. Windows: build-linux-docker.bat.
#
#   packaging/linux/build-in-docker.sh [--dirty]
#
# Environment: QT_DOCS_HOST  the Qt documentation root on the host [~/Qt/Docs]
#              OUT_HOST      where the packages go                 [<repo>/packaging/linux/dist]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
QT_DOCS_HOST="${QT_DOCS_HOST:-$HOME/Qt/Docs}"
OUT_HOST="${OUT_HOST:-$HERE/dist}"
mkdir -p "$OUT_HOST"
docker build -t xscopes-linux-build "$HERE"
docker run --rm -v "$REPO:/src:ro" -v "$QT_DOCS_HOST:/opt/Qt/Docs:ro" -v "$OUT_HOST:/out" \
    xscopes-linux-build "$@"
