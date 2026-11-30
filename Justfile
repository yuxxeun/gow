install:
    cd api && go mod tidy
    cd ../web && pnpm install

build-web:
    cd web && pnpm build

build-api:
    cd api && go build -o bin/api

build:
    just build-web
    just build-api

dev-api:
    cd api && go run .

dev:
    cd web && pnpm dev

run:
    cd api && go run .

test:
    cd api && go test ./...
    cd ../web && pnpm exec vitest run
