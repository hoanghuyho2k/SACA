# Build the Flutter web client with the official Flutter SDK archive.
FROM debian:bookworm-slim AS flutter-build
ARG FLUTTER_VERSION=3.47.5
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git tar xz-utils \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
       | tar -xJ -C /opt
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
RUN git config --global --add safe.directory /opt/flutter \
    && flutter config --enable-web
WORKDIR /app/frontend
COPY frontend/ ./
RUN flutter pub get && flutter build web --release

# Run the API and serve the built Flutter app from the same origin.
FROM python:3.11-slim AS runtime
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY backend/ ./backend/
COPY data/processed/ ./data/processed/
COPY --from=flutter-build /app/frontend/build/web ./frontend/build/web
EXPOSE 8000
CMD ["sh", "-c", "uvicorn backend.app:app --host 0.0.0.0 --port ${PORT:-8000}"]
