FROM golang:1-alpine@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280 AS builder

WORKDIR /src

ENV CGO_ENABLED=0
ENV GOTOOLCHAIN=local

COPY go.mod go.sum ./

RUN go mod download && go mod verify

COPY *.go ./

RUN go build -mod=readonly -trimpath -o /api .

FROM scratch

LABEL org.opencontainers.image.title="SecureNotes API"
LABEL org.opencontainers.image.description="Hardened SecureNotes REST API"

COPY --from=builder /api /api

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["/api"]
