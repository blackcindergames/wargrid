# Offscreen captures on Apple Silicon (docs/guide/13-testing-and-tooling.md): Linux Godot under Xvfb with Mesa's software OpenGL.
FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e
RUN apt-get update && apt-get install -y --no-install-recommends \
    xvfb xauth libgl1 libgl1-mesa-dri libglx-mesa0 libegl1 libxcursor1 libxinerama1 libxrandr2 libxi6 libxext6 libxrender1 \
    libfontconfig1 libdbus-1-3 libxkbcommon0 libxkbcommon-x11-0 ca-certificates curl unzip rsync && rm -rf /var/lib/apt/lists/*
ARG GODOT_VERSION=4.8-stable
# SHA-256 of Godot_v<version>_linux.arm64.zip, checked against the release's SHA512-SUMS.txt; godot-builds hosts pre-releases.
ARG GODOT_SHA256=0d9b5588338eec74d190e0b48f2c5667a67dbfc6571be2ef1372a1363fdda8eb
ARG GODOT_REPO=godot
RUN curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/$GODOT_REPO/releases/download/$GODOT_VERSION/Godot_v${GODOT_VERSION}_linux.arm64.zip" \
    && echo "$GODOT_SHA256  /tmp/godot.zip" | sha256sum -c - \
    && unzip /tmp/godot.zip -d /opt/godot && rm /tmp/godot.zip \
    && ln -s "/opt/godot/Godot_v${GODOT_VERSION}_linux.arm64" /usr/local/bin/godot
