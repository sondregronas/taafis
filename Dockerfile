ARG PYTHON_VERSION=3.13

# Install wheels on the build host so ARMv7 needs no emulated commands.
FROM --platform=$BUILDPLATFORM python:${PYTHON_VERSION}-slim AS builder
COPY requirements.txt .
ARG BUILDPLATFORM
ARG TARGETPLATFORM
RUN if [ "$BUILDPLATFORM" != "$TARGETPLATFORM" ]; then \
        case "$TARGETPLATFORM" in \
            linux/amd64) arch=x86_64 ;; \
            linux/arm64|linux/arm64/v8) arch=aarch64 ;; \
            linux/arm/v7) arch=armv7l ;; \
            *) echo "Unsupported cross-build target: $TARGETPLATFORM" >&2; exit 1 ;; \
        esac; \
        set -- --platform "manylinux_2_28_$arch" --platform "manylinux2014_$arch"; \
    fi && \
    pip install --no-cache-dir --only-binary=:all: "$@" --target=/packages -r requirements.txt

FROM python:${PYTHON_VERSION}-slim
ENV TZ='Europe/Oslo'
ENV WEBHOOK_SECRET='secret'
ENV PYTHONPATH=/packages
ENV PATH="/packages/bin:$PATH"

COPY --from=builder /packages /packages
WORKDIR /taafis
COPY . /taafis

EXPOSE 8000
CMD ["python", "app.py"]
