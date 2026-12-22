# The tar of the x86-64 image fails under emulation on an Apple processor, so this stage unpacks the Swift SDK without emulation.
FROM --platform=$BUILDPLATFORM debian:bookworm-slim AS sdk
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates
RUN curl -fsSL -o /sdk.tar.gz https://download.swift.org/swift-6.4.4-release/android-sdk/swift-6.4.4-RELEASE/swift-6.4.4-RELEASE_android.artifactbundle.tar.gz \
    && echo "02cbb6152920de71709c135d21e4b6797ee136825f834ed68396246f4a20f770  /sdk.tar.gz" | sha256sum -c \
    && mkdir /sdk && tar -xzf /sdk.tar.gz -C /sdk

# The Android NDK and build tools for Linux exist only for x86-64.
FROM swift:6.4.4

ENV ANDROID_HOME=/opt/android
ENV ANDROID_NDK_HOME=$ANDROID_HOME/ndk/30.0.16248370
ENV PATH=$PATH:$ANDROID_HOME/platform-tools:/opt/gradle-9.9.4/bin

RUN apt-get update && apt-get install -y --no-install-recommends openjdk-21-jdk-headless unzip curl && rm -rf /var/lib/apt/lists/*

# This step accepts the Android SDK License Agreement: https://developer.android.com/studio/terms
RUN curl -fsSL -o /tmp/tools.zip https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip \
    && echo "004febf4fc1c08a429c3a8bb9811ce5b48c69652  /tmp/tools.zip" | sha1sum -c \
    && unzip -q /tmp/tools.zip -d /tmp && mkdir -p $ANDROID_HOME/cmdline-tools && mv /tmp/cmdline-tools $ANDROID_HOME/cmdline-tools/latest && rm /tmp/tools.zip \
    && yes | $ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager --licenses > /dev/null \
    && $ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager "platform-tools" "platforms;android-37.1" "build-tools;36.0.0" "ndk;30.0.16248370"

RUN curl -fsSL -o /tmp/gradle.zip https://services.gradle.org/distributions/gradle-9.9.4-bin.zip \
    && echo "b2e9488498a2495d12f499d55c9a16fc48b1961ef051d384e13276e333de9f9b  /tmp/gradle.zip" | sha256sum -c \
    && unzip -q /tmp/gradle.zip -d /opt && rm /tmp/gradle.zip

COPY --from=sdk /sdk /tmp/sdk
RUN swift sdk install /tmp/sdk/swift-6.4.4-RELEASE_android.artifactbundle && rm -r /tmp/sdk
