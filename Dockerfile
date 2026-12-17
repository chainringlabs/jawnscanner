# The same Rust major.minor as rust-toolchain.toml, so the image is built with the
# Rust that CI tests on. The shared workflow lint fails when they differ.
FROM rust:1.100-slim-trixie@sha256:391b75c3f92c9be38199a8c5b93a4e05394f1b33e288aac99f327706f918a578 AS builder

# aws-lc-sys (TLS) compiles C code.
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY Cargo.toml Cargo.lock ./
RUN mkdir src && echo "fn main() {}" > src/main.rs
# --locked: build exactly what Cargo.lock names, or fail. Without it a stale
# lock would be re-resolved here, outside the 7-day publish age.
RUN cargo build --release --locked
RUN rm -rf src

COPY src ./src
RUN touch src/main.rs && cargo build --release --locked

# Runtime: the 3-day-delayed, signature-verified copy of gcr.io/distroless/cc-debian13:nonroot
# published by chainringlabs/base-images. Renovate moves the digest when `aged` moves.
FROM ghcr.io/chainringlabs/base/cc-debian13-nonroot:aged@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd

COPY --from=builder /app/target/release/jawnscanner /

EXPOSE 9101

ENTRYPOINT ["/jawnscanner"]
