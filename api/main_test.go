package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	"github.com/gofiber/fiber/v2"
	"github.com/yuxxeun/gow/api/models"
	"github.com/yuxxeun/gow/api/routes"
)

type createdURL struct {
	ID          uint   `json:"id"`
	OriginalURL string `json:"original_url"`
	ShortCode   string `json:"short_code"`
	ShortURL    string `json:"short_url"`
}

type listURLs struct {
	Data []createdURL `json:"data"`
}

func newTestApp(t *testing.T) *fiber.App {
	t.Helper()
	models.DB = models.OpenDatabase(filepath.Join(t.TempDir(), "test.db"))
	if sqlDB, err := models.DB.DB(); err == nil {
		t.Cleanup(func() {
			_ = sqlDB.Close()
		})
	}
	t.Setenv("WEB_DIST", filepath.Join(t.TempDir(), "no-frontend"))
	t.Setenv("BASE_URL", "http://localhost:8000")

	app := fiber.New()
	routes.SetupRoutes(app)
	return app
}

func request(t *testing.T, app *fiber.App, method, target, body string) *http.Response {
	t.Helper()
	var reader *bytes.Reader
	if body == "" {
		reader = bytes.NewReader(nil)
	} else {
		reader = bytes.NewReader([]byte(body))
	}
	req := httptest.NewRequest(method, target, reader)
	req.Header.Set("Content-Type", "application/json")
	resp, err := app.Test(req, -1)
	if err != nil {
		t.Fatalf("request gagal: %v", err)
	}
	return resp
}

func TestShortenerFlow(t *testing.T) {
	app := newTestApp(t)

	resp := request(t, app, http.MethodPost, "/api/urls", `{
		"original_url": "example.com/artikel/yang/panjang",
		"short_code": "docs",
		"description": "dokumentasi"
	}`)
	if resp.StatusCode != http.StatusCreated {
		t.Fatalf("POST status = %d, ingin 201", resp.StatusCode)
	}

	var created struct {
		Data createdURL `json:"data"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&created); err != nil {
		t.Fatalf("decode response gagal: %v", err)
	}
	if created.Data.ShortCode != "docs" {
		t.Fatalf("short_code = %q, ingin docs", created.Data.ShortCode)
	}
	if created.Data.OriginalURL != "https://example.com/artikel/yang/panjang" {
		t.Fatalf("original_url = %q", created.Data.OriginalURL)
	}
	if created.Data.ShortURL != "http://localhost:8000/docs" {
		t.Fatalf("short_url = %q", created.Data.ShortURL)
	}

	resp = request(t, app, http.MethodGet, "/api/urls", "")
	var list listURLs
	if err := json.NewDecoder(resp.Body).Decode(&list); err != nil {
		t.Fatalf("decode list gagal: %v", err)
	}
	if len(list.Data) != 1 {
		t.Fatalf("jumlah URL = %d, ingin 1", len(list.Data))
	}

	resp = request(t, app, http.MethodGet, "/docs", "")
	if resp.StatusCode != http.StatusFound {
		t.Fatalf("redirect status = %d, ingin 302", resp.StatusCode)
	}
	if got := resp.Header.Get("Location"); got != created.Data.OriginalURL {
		t.Fatalf("Location = %q, ingin %q", got, created.Data.OriginalURL)
	}

	resp = request(t, app, http.MethodDelete, "/api/urls/docs", "")
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("DELETE status = %d, ingin 200", resp.StatusCode)
	}

	resp = request(t, app, http.MethodGet, "/docs", "")
	if resp.StatusCode != http.StatusNotFound {
		t.Fatalf("redirect setelah hapus = %d, ingin 404", resp.StatusCode)
	}
}

func TestDuplicateAliasDitolak(t *testing.T) {
	app := newTestApp(t)

	body := `{"original_url":"https://example.com","short_code":"duplikat"}`
	if resp := request(t, app, http.MethodPost, "/api/urls", body); resp.StatusCode != http.StatusCreated {
		t.Fatalf("POST pertama = %d, ingin 201", resp.StatusCode)
	}
	if resp := request(t, app, http.MethodPost, "/api/urls", body); resp.StatusCode != http.StatusConflict {
		t.Fatalf("POST kedua = %d, ingin 409", resp.StatusCode)
	}
}
