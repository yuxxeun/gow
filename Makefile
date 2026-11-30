.PHONY: install build build-api build-web dev-api dev-web run test clean

install:
	cd api && go mod tidy
	cd web && pnpm install

build-web:
	cd web && pnpm build

build-api:
	cd api && go build -o bin/api

build: build-web build-api

dev-api:
	cd api && go run .

dev-web:
	cd web && pnpm dev

run:
	cd api && go run .

test:
	cd api && go test ./...
	cd web && pnpm exec vitest run

clean:
	cd web && pnpm clean
	cd api && go clean
