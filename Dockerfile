FROM node:22-alpine AS web

WORKDIR /web
RUN corepack enable
COPY web/package.json web/pnpm-lock.yaml web/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY web/ ./
RUN pnpm build

FROM golang:1.24-alpine AS api

ENV CGO_ENABLED=0
ENV APP_PORT=8000
ENV WEB_DIST=./web/dist

WORKDIR /app
COPY api/go.mod api/go.sum ./
RUN go mod download
COPY api/ ./
COPY --from=web /web/dist ./web/dist

RUN go build -o /main .
EXPOSE 8000
CMD ["/main"]
