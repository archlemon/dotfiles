# Multi-stage build: static binary on distroless.
FROM golang:1.26-alpine AS build
WORKDIR /src
COPY go.mod go.sum* ./
RUN go mod download
COPY . .
ARG VERSION=dev
# MAIN_PACKAGE mirrors the workflow/Makefile setting; change all three together.
ARG MAIN_PACKAGE=.
RUN CGO_ENABLED=0 go build -trimpath \
    -ldflags="-s -w -X main.version=${VERSION}" \
    -o /out/app ${MAIN_PACKAGE}

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/app /app
ENTRYPOINT ["/app"]
