FROM golang:1.24-alpine

ENV CGO_ENABLED=0
ENV APP_PORT=8000

WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .

RUN go build -o /main .
EXPOSE 8000
CMD ["/main"]
