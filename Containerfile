# niri-atomic: Fedora Atomic + niri + Dux Shell.
# Base: Fedora's own desktop-less atomic image (what Silverblue/Kinoite are built on).
ARG FEDORA_VERSION=45
FROM quay.io/fedora-ostree-desktops/base-atomic:${FEDORA_VERSION}

ARG FEDORA_VERSION
# Where this image is published. Its signature policy trusts only this repository,
# so forks must pass their own (CI does this automatically).
ARG IMAGE_REF=ghcr.io/woongzeyi/niri-atomic

COPY build_files/ /tmp/build/
# Copied into place by build.sh after the packages are installed.
COPY system_files/ /tmp/build/system_files/

RUN --mount=type=cache,dst=/var/cache/libdnf5 \
    FEDORA_VERSION=${FEDORA_VERSION} IMAGE_REF=${IMAGE_REF} bash /tmp/build/build.sh && \
    rm -rf /tmp/build

RUN bootc container lint

LABEL org.opencontainers.image.title="niri-atomic" \
      org.opencontainers.image.description="Fedora Atomic with niri + Dux Shell" \
      org.opencontainers.image.source="https://github.com/woongzeyi/niri-atomic"
