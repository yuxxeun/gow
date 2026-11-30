package main

import (
	"log"
	"os"
	"strings"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/cors"
	"github.com/gofiber/fiber/v2/middleware/recover"
	"github.com/joho/godotenv"
	"github.com/yuxxeun/gow/api/models"
	"github.com/yuxxeun/gow/api/routes"
)

func main() {
	// .env opsional: aplikasi tetap bisa jalan dengan environment/default.
	_ = godotenv.Load()

	models.ConnectDatabase()

	app := fiber.New(fiber.Config{
		AppName: "URL Shortener",
	})
	app.Use(recover.New())
	app.Use(cors.New(cors.Config{
		AllowOrigins: "*",
		AllowMethods: "GET,POST,PATCH,DELETE,OPTIONS",
		AllowHeaders: "Origin,Content-Type,Accept",
	}))

	routes.SetupRoutes(app)

	port := strings.TrimSpace(os.Getenv("APP_PORT"))
	if port == "" {
		port = "8000"
	}

	log.Printf("URL shortener siap di http://localhost:%s", port)
	log.Fatal(app.Listen(":" + port))
}
