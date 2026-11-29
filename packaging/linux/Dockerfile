# Ubuntu 22.04 build environment for the Linux packages: what is built here runs on glibc 2.34
# and newer (Ubuntu 22.04, Debian 12, Fedora 36, RHEL 9 and later). Used by build-linux-docker.bat
# and build-in-docker.sh, which mount the repository at /src (read only), the Qt documentation at
# /opt/Qt/Docs (for the Qt notices) and the output folder at /out.
FROM ubuntu:22.04
ARG QT_VERSION=6.12.0
ENV DEBIAN_FRONTEND=noninteractive

# Compiler, packaging tools, libusb, and the libraries Qt's xcb plugin links (linuxdeploy has
# to find them to decide what to bundle)
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential git python3 python3-pip ca-certificates curl file dpkg-dev \
        libusb-1.0-0-dev libgl1-mesa-dev libegl1 libglib2.0-0 libfontconfig1 libfreetype6 \
        libdbus-1-3 libssl3 libxkbcommon0 libxkbcommon-x11-0 libxcb-cursor0 libxcb-icccm4 \
        libxcb-image0 libxcb-keysyms1 libxcb-randr0 libxcb-render-util0 libxcb-shape0 \
        libxcb-xinerama0 libxcb-xkb1 libxcb-glx0 libwayland-client0 libwayland-cursor0 \
        libwayland-egl1 \
    && rm -rf /var/lib/apt/lists/*

# Qt from the official Qt mirrors
RUN pip3 install --no-cache-dir aqtinstall \
    && cd /tmp && aqt install-qt linux desktop "$QT_VERSION" linux_gcc_64 -m qtserialport -O /opt/Qt \
    && rm -f /tmp/aqtinstall.log

# linuxdeploy and its Qt plugin (official GitHub releases); the build log prints their hashes
RUN mkdir -p /opt/tools && cd /opt/tools \
    && curl -sSfLO https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage \
    && curl -sSfLO https://github.com/linuxdeploy/linuxdeploy-plugin-qt/releases/download/continuous/linuxdeploy-plugin-qt-x86_64.AppImage \
    && chmod +x ./*.AppImage && sha256sum ./*.AppImage

ENV QTDIR=/opt/Qt/$QT_VERSION/gcc_64 QT_DOCS=/opt/Qt/Docs LINUXDEPLOY_DIR=/opt/tools WORK=/work OUT=/out
ENTRYPOINT ["/bin/bash", "/src/packaging/linux/build-linux.sh"]
