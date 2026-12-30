# syntax=docker/dockerfile:1
# Multi-stage Dockerfile for the whole project (requires BuildKit).
#
#   Web (default target, nginx image):
#     docker build -t essentiel-frontend .
#   Backend API:
#     docker build --target backend -t essentiel-backend-api .
#   Android APK + AAB, written to ./dist:
#     docker build --target android --output type=local,dest=dist .
#
# Android uses lib/environments/prod.dart; add --build-arg BUILD_ENV=dev if you
# don't have it. It is signed with the debug key unless you pass the release
# keystore (key alias "essentiel"):
#     --build-arg SIGNING=release
#     --secret id=keystore,src=/path/to/release.keystore
#     --secret id=keystore_password,env=KEYSTORE_PASSWORD

ARG ANDROID_PLATFORM=linux/amd64

# ---------------------------------------------------------------------------
# Flutter SDK, shared by the web and Android builds
# ---------------------------------------------------------------------------
FROM ubuntu:24.04 AS flutter-base

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*

# Install Flutter SDK
ENV FLUTTER_VERSION=3.22.3
RUN git clone https://github.com/flutter/flutter.git /flutter && \
    cd /flutter && \
    git checkout ${FLUTTER_VERSION} && \
    /flutter/bin/flutter --version

ENV PATH="/flutter/bin:${PATH}"

WORKDIR /app
RUN flutter config --no-analytics

# ---------------------------------------------------------------------------
# Android (x86_64 only: Google ships no arm64 Linux build tools)
# ---------------------------------------------------------------------------
FROM --platform=${ANDROID_PLATFORM} flutter-base AS android-builder

RUN apt-get update && apt-get install -y openjdk-17-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_CMDLINE_TOOLS_VERSION=11076708

# Accepting the licences lets Gradle fetch any other SDK component it needs
RUN curl -fsSL -o /tmp/tools.zip \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip" && \
    mkdir -p "$ANDROID_HOME/cmdline-tools" && \
    unzip -q /tmp/tools.zip -d "$ANDROID_HOME/cmdline-tools" && \
    mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest" && \
    rm /tmp/tools.zip && \
    yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --licenses > /dev/null && \
    "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" \
        "platform-tools" "platforms;android-35" "build-tools;34.0.0"

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Includes .git: android/app/build.gradle derives the version from git tags
COPY . .

ARG BUILD_ENV=prod
# Secrets are not part of the layer cache key: SIGNING is, so that switching to
# release signing cannot reuse a debug-signed build
ARG SIGNING=debug
RUN --mount=type=secret,id=keystore \
    --mount=type=secret,id=keystore_password \
    set -e; \
    if [ "$SIGNING" = "release" ]; then \
        test -s /run/secrets/keystore && test -s /run/secrets/keystore_password \
            || { echo "SIGNING=release needs the keystore and keystore_password secrets" >&2; exit 1; }; \
        mkdir -p /root/.droid; \
        printf 'keystore=/run/secrets/keystore\nkeyPassword=%s\n' \
            "$(cat /run/secrets/keystore_password)" \
            > /root/.droid/essentiel.keystore.properties; \
    fi; \
    flutter build apk --release -t "lib/environments/${BUILD_ENV}.dart"; \
    flutter build appbundle --release -t "lib/environments/${BUILD_ENV}.dart"; \
    rm -rf /root/.droid

FROM scratch AS android
COPY --from=android-builder /app/build/app/outputs/flutter-apk/app-release.apk /
COPY --from=android-builder /app/build/app/outputs/bundle/release/app-release.aab /

# ---------------------------------------------------------------------------
# Backend API (keep in sync with backend-api/Dockerfile)
# ---------------------------------------------------------------------------
FROM golang:1.26-alpine AS backend-builder
WORKDIR /app
COPY backend-api/go.mod backend-api/go.sum ./
RUN go mod download
COPY backend-api/ .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o server ./cmd/server

FROM gcr.io/distroless/static-debian12 AS backend
COPY --from=backend-builder /app/server /server
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/server"]

# ---------------------------------------------------------------------------
# Web
# ---------------------------------------------------------------------------
FROM flutter-base AS flutter-builder
RUN flutter config --enable-web

# Copy dependency files
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Copy source code
COPY . .

# Build for production
ARG BUILD_ENV=prod
ARG VERSION_NAME=1.0.0-web
ARG VERSION_CODE=1

# Build with version
RUN echo "Building version: $VERSION_NAME (code: $VERSION_CODE)" && \
    flutter build web \
        --release \
        --base-href="/" \
        --tree-shake-icons \
        --build-name="$VERSION_NAME" \
        --build-number="$VERSION_CODE" \
        -t lib/environments/web_${BUILD_ENV}.dart

# Serve with nginx. Must stay the last stage: it is the default target
FROM nginx:alpine AS web

# Build argument to determine which nginx config to use
ARG BUILD_ENV=prod

# Copy Flutter web build
COPY --from=flutter-builder /app/build/web /usr/share/nginx/html

# Copy both nginx configs
COPY nginx.conf /etc/nginx/nginx-prod.conf.template
COPY nginx-dev.conf /etc/nginx/nginx-dev.conf.template

# Set environment variable for entrypoint to use
ENV BUILD_ENV=${BUILD_ENV}

# Copy entrypoint script
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

# Expose port
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost/healthz || exit 1

# Use custom entrypoint to substitute env vars
ENTRYPOINT ["/docker-entrypoint.sh"]
