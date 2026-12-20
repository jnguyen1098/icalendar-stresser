FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libc6-dev make valgrind \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /work
