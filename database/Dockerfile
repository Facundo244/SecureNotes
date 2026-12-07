FROM redis:8-alpine@sha256:87c61606a75b9881ae72965b6c1e3a6d676294877cad108035812c34b06b7434

LABEL org.opencontainers.image.title="SecureNotes Database"
LABEL org.opencontainers.image.description="Hardened Redis database"

USER root

# Mitigacion CVE-2026-140044 cuando se scaneo con trivy
#RUN apk upgrade --no-cache busybox busybox-binsh ssl_client

COPY --chown=0:0 --chmod=0444 redis.conf /etc/securenotes-redis.conf

RUN mkdir -p /data && \
    chown 10001:10001 /data && \
    chmod 0750 /data

WORKDIR /data

USER 10001:10001

EXPOSE 6379

CMD ["redis-server", "/etc/securenotes-redis.conf"]
