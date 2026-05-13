FROM golang:1.22-alpine AS builder
RUN apk add --no-cache git
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY *.go ./
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o ghostvpn-server .

FROM alpine:3.19
RUN apk add --no-cache tor curl ca-certificates

WORKDIR /app
COPY --from=builder /app/ghostvpn-server .

RUN mkdir -p /tmp/ghostvpn-tor-data

EXPOSE 7070 9050 9051

CMD ["./ghostvpn-server"]
