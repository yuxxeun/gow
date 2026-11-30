package routes

import (
	"os"
	"strings"

	"github.com/gofiber/fiber/v2"
	"github.com/yuxxeun/gow/api/controllers/urlcontroller"
)

// SetupRoutes mendaftarkan API, frontend statis, dan redirect short URL.
func SetupRoutes(app *fiber.App) {
	app.Get("/api/health", func(c *fiber.Ctx) error {
		return c.JSON(fiber.Map{"status": "ok"})
	})

	api := app.Group("/api")
	urls := api.Group("/urls")
	urls.Get("/", urlcontroller.Index)
	urls.Post("/", urlcontroller.Create)
	urls.Get("/:id", urlcontroller.Show)
	urls.Patch("/:id", urlcontroller.Update)
	urls.Delete("/:id", urlcontroller.Delete)

	// Kompatibilitas dengan rute lama.
	v1 := api.Group("/v1")
	legacy := v1.Group("/url")
	legacy.Get("/", urlcontroller.Index)
	legacy.Post("/", urlcontroller.Create)
	legacy.Get("/:id", urlcontroller.Show)
	legacy.Patch("/:id", urlcontroller.Update)
	legacy.Delete("/:id", urlcontroller.Delete)

	// Serve build frontend bila tersedia. Middleware ini meneruskan request
	// yang bukan file ke rute berikutnya, jadi /kode tetap bisa di-redirect.
	dist := strings.TrimSpace(os.Getenv("WEB_DIST"))
	if dist == "" {
		dist = "../web/dist"
	}
	if info, err := os.Stat(dist); err == nil && info.IsDir() {
		app.Static("/", dist, fiber.Static{Index: "index.html"})
	}

	app.Get("/s/:code", urlcontroller.Redirect)
	app.Get("/:code", urlcontroller.Redirect)
}
