# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Build corvi-browser-setup, the first-login browser picker (Rust, libcosmic),
# from its own repository. Only the finished program and the browser icons
# end up in the image.
FROM registry.fedoraproject.org/fedora:45 AS browser-setup
ARG BROWSER_SETUP_REPO=https://github.com/STiAT/corvi-browser-setup.git
ARG BROWSER_SETUP_REF=main
RUN dnf5 install -y \
        cargo rust gcc git pkgconf-pkg-config jq \
        libxkbcommon-devel wayland-devel fontconfig-devel freetype-devel expat-devel && \
    dnf5 clean all
# Changes whenever the branch gets a new commit, so the clone below isn't
# served from the build cache with an old version
ADD https://api.github.com/repos/STiAT/corvi-browser-setup/commits/${BROWSER_SETUP_REF} /tmp/browser-setup-commit.json
RUN git clone --depth 1 --branch "${BROWSER_SETUP_REF}" "${BROWSER_SETUP_REPO}" /src
WORKDIR /src
RUN --mount=type=cache,dst=/root/.cargo/registry \
    --mount=type=cache,dst=/root/.cargo/git \
    --mount=type=cache,dst=/src/target \
    cargo build --release --locked && \
    install -Dm755 target/release/corvi-browser-setup /out/usr/bin/corvi-browser-setup
# The browsers' icons from Flathub, so the app shows them right away, offline too
COPY build_files/fetch-browser-icons.sh /usr/local/bin/fetch-browser-icons.sh
RUN bash /usr/local/bin/fetch-browser-icons.sh /src /out/usr/share/corvi-browser-setup/icons

# Base Image
FROM ghcr.io/ublue-os/base-main:latest
## Other possible base images include:
# FROM ghcr.io/ublue-os/bazzite:testing
# FROM ghcr.io/ublue-os/aurora:stable
# FROM ghcr.io/ublue-os/bluefin-nvidia-open:stable
# 
# ... and so on, here are more base images
# Universal Blue Images: https://github.com/orgs/ublue-os/packages
# Fedora base image: quay.io/fedora/fedora-bootc:44
# CentOS base images: quay.io/centos-bootc/centos-bootc:stream10

### [IM]MUTABLE /opt
## Some bootable images, like Fedora, have /opt symlinked to /var/opt, in order to
## make it mutable/writable for users. However, some packages write files to this directory,
## thus its contents might be wiped out when bootc deploys an image, making it troublesome for
## some packages. Eg, google-chrome, docker-desktop.
##
## Uncomment the following line if one desires to make /opt immutable and be able to be used
## by the package manager.

# RUN rm /opt && mkdir /opt

### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

# First-login browser picker (desktop entries come from system_files)
COPY --from=browser-setup /out/ /

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
