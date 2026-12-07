FROM golang:1-alpine@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280 AS builder

WORKDIR /src

ENV CGO_ENABLED=0
ENV GOTOOLCHAIN=local

COPY go.mod ./
COPY *.go ./
COPY index.html app.js style.css ./

RUN go build -mod=readonly -trimpath -o /frontend .

FROM scratch

LABEL org.opencontainers.image.title="SecureNotes Frontend"
LABEL org.opencontainers.image.description="Hardened SecureNotes frontend"

COPY --from=builder /frontend /frontend

USER 10001:10001

EXPOSE 8080

ENTRYPOINT ["/frontend"]
