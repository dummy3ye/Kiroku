FROM ghcr.io/cirruslabs/flutter:stable

USER root

RUN apt-get update \
    && apt-get install --no-install-recommends -y pre-commit \
    && rm -rf /var/lib/apt/lists/*
