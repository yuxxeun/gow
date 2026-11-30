package urlcontroller

import (
	"crypto/rand"
	"errors"
	"math/big"
	"net/url"
	"os"
	"regexp"
	"strconv"
	"strings"

	"github.com/gofiber/fiber/v2"
	"github.com/yuxxeun/gow/api/models"
	"gorm.io/gorm"
)

type urlInput struct {
	OriginalURL string  `json:"original_url"`
	ShortCode   string  `json:"short_code"`
	Description *string `json:"description"`
}

type urlDTO struct {
	ID          uint   `json:"id"`
	OriginalURL string `json:"original_url"`
	ShortCode   string `json:"short_code"`
	ShortURL    string `json:"short_url"`
	Description string `json:"description"`
	Clicks      uint64 `json:"clicks"`
	CreatedAt   string `json:"created_at"`
}

var (
	aliasRegexp     = regexp.MustCompile(`^[A-Za-z0-9_-]{3,64}$`)
	reservedAliases = map[string]bool{
		"api": true, "health": true, "assets": true, "static": true, "favicon.ico": true,
	}
	errAliasTaken = errors.New("kode pendek sudah digunakan")
)

const alphabet = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

func fail(c *fiber.Ctx, status int, message string) error {
	return c.Status(status).JSON(fiber.Map{"message": message})
}

func baseURL(c *fiber.Ctx) string {
	if configured := strings.TrimSpace(os.Getenv("BASE_URL")); configured != "" {
		return strings.TrimRight(configured, "/")
	}

	host := strings.TrimSpace(c.Get(fiber.HeaderHost))
	if host == "" {
		host = c.Hostname()
	}

	scheme := "http"
	if c.Protocol() == "https" || strings.EqualFold(c.Get(fiber.HeaderXForwardedProto), "https") {
		scheme = "https"
	}

	return scheme + "://" + host
}

func toDTO(c *fiber.Ctx, u models.Url) urlDTO {
	return urlDTO{
		ID:          u.ID,
		OriginalURL: u.OriginalURL,
		ShortCode:   u.ShortCode,
		ShortURL:    baseURL(c) + "/" + u.ShortCode,
		Description: u.Description,
		Clicks:      u.Clicks,
		CreatedAt:   u.CreatedAt.Format("2006-01-02T15:04:05Z07:00"),
	}
}

func normalizeURL(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return "", errors.New("URL tidak boleh kosong")
	}
	if !strings.Contains(raw, "://") {
		raw = "https://" + raw
	}

	parsed, err := url.ParseRequestURI(raw)
	if err != nil || parsed.Host == "" {
		return "", errors.New("URL tidak valid")
	}
	if parsed.Scheme != "http" && parsed.Scheme != "https" {
		return "", errors.New("URL harus menggunakan http atau https")
	}

	return raw, nil
}

func normalizeAlias(raw string) (string, error) {
	alias := strings.TrimSpace(raw)
	if alias == "" {
		return "", nil
	}
	if !aliasRegexp.MatchString(alias) {
		return "", errors.New("kode pendek hanya boleh huruf, angka, '-' atau '_' (3-64 karakter)")
	}
	if reservedAliases[strings.ToLower(alias)] {
		return "", errors.New("kode pendek tersebut dicadangkan")
	}
	return alias, nil
}

func randomCode(length int) (string, error) {
	result := make([]byte, length)
	max := big.NewInt(int64(len(alphabet)))
	for i := range result {
		n, err := rand.Int(rand.Reader, max)
		if err != nil {
			return "", err
		}
		result[i] = alphabet[n.Int64()]
	}
	return string(result), nil
}

func codeExists(code string, excludeID uint) (bool, error) {
	query := models.DB.Model(&models.Url{}).Where("short_code = ?", code)
	if excludeID != 0 {
		query = query.Where("id <> ?", excludeID)
	}
	var count int64
	if err := query.Count(&count).Error; err != nil {
		return false, err
	}
	return count > 0, nil
}

func chooseCode(custom string, excludeID uint) (string, error) {
	if custom != "" {
		exists, err := codeExists(custom, excludeID)
		if err != nil {
			return "", err
		}
		if exists {
			return "", errAliasTaken
		}
		return custom, nil
	}

	for attempt := 0; attempt < 10; attempt++ {
		code, err := randomCode(6)
		if err != nil {
			return "", err
		}
		exists, err := codeExists(code, excludeID)
		if err != nil {
			return "", err
		}
		if !exists {
			return code, nil
		}
	}

	return "", errors.New("gagal membuat kode pendek, silakan coba lagi")
}

func isUniqueError(err error) bool {
	if err == nil {
		return false
	}
	message := strings.ToLower(err.Error())
	return strings.Contains(message, "unique constraint") || strings.Contains(message, "duplicate")
}

func findURL(identifier string) (models.Url, error) {
	var u models.Url
	query := models.DB.Where("short_code = ?", identifier)
	if id, err := strconv.ParseUint(identifier, 10, 64); err == nil {
		query = models.DB.Where("id = ?", id)
	}
	err := query.First(&u).Error
	return u, err
}

// Index mengembalikan semua URL terbaru.
func Index(c *fiber.Ctx) error {
	var urls []models.Url
	if err := models.DB.Order("created_at desc").Find(&urls).Error; err != nil {
		return fail(c, fiber.StatusInternalServerError, "Gagal mengambil data")
	}

	data := make([]urlDTO, 0, len(urls))
	for _, u := range urls {
		data = append(data, toDTO(c, u))
	}
	return c.JSON(fiber.Map{"data": data})
}

// Show mengembalikan satu URL berdasarkan id atau kode pendek.
func Show(c *fiber.Ctx) error {
	u, err := findURL(c.Params("id"))
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return fail(c, fiber.StatusNotFound, "Data tidak ditemukan")
		}
		return fail(c, fiber.StatusInternalServerError, "Terjadi kesalahan")
	}
	return c.JSON(fiber.Map{"data": toDTO(c, u)})
}

// Create membuat URL pendek baru.
func Create(c *fiber.Ctx) error {
	var input urlInput
	if err := c.BodyParser(&input); err != nil {
		return fail(c, fiber.StatusBadRequest, "Format data tidak valid")
	}

	original, err := normalizeURL(input.OriginalURL)
	if err != nil {
		return fail(c, fiber.StatusBadRequest, err.Error())
	}
	alias, err := normalizeAlias(input.ShortCode)
	if err != nil {
		return fail(c, fiber.StatusBadRequest, err.Error())
	}
	code, err := chooseCode(alias, 0)
	if err != nil {
		if errors.Is(err, errAliasTaken) {
			return fail(c, fiber.StatusConflict, "Kode pendek sudah digunakan")
		}
		return fail(c, fiber.StatusInternalServerError, err.Error())
	}

	u := models.Url{
		OriginalURL: original,
		ShortCode:   code,
		Description: strings.TrimSpace(valueOrEmpty(input.Description)),
	}
	if err := models.DB.Create(&u).Error; err != nil {
		if isUniqueError(err) {
			return fail(c, fiber.StatusConflict, "Kode pendek sudah digunakan")
		}
		return fail(c, fiber.StatusInternalServerError, "Gagal menyimpan data")
	}

	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"data": toDTO(c, u)})
}

// Update mengubah URL, kode pendek, atau deskripsi.
func Update(c *fiber.Ctx) error {
	u, err := findURL(c.Params("id"))
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return fail(c, fiber.StatusNotFound, "Data tidak ditemukan")
		}
		return fail(c, fiber.StatusInternalServerError, "Terjadi kesalahan")
	}

	var input urlInput
	if err := c.BodyParser(&input); err != nil {
		return fail(c, fiber.StatusBadRequest, "Format data tidak valid")
	}

	if input.OriginalURL != "" {
		original, err := normalizeURL(input.OriginalURL)
		if err != nil {
			return fail(c, fiber.StatusBadRequest, err.Error())
		}
		u.OriginalURL = original
	}
	if input.Description != nil {
		u.Description = strings.TrimSpace(*input.Description)
	}
	if input.ShortCode != "" {
		alias, err := normalizeAlias(input.ShortCode)
		if err != nil {
			return fail(c, fiber.StatusBadRequest, err.Error())
		}
		code, err := chooseCode(alias, u.ID)
		if err != nil {
			if errors.Is(err, errAliasTaken) {
				return fail(c, fiber.StatusConflict, "Kode pendek sudah digunakan")
			}
			return fail(c, fiber.StatusInternalServerError, err.Error())
		}
		u.ShortCode = code
	}

	if err := models.DB.Save(&u).Error; err != nil {
		if isUniqueError(err) {
			return fail(c, fiber.StatusConflict, "Kode pendek sudah digunakan")
		}
		return fail(c, fiber.StatusInternalServerError, "Gagal mengupdate data")
	}

	return c.JSON(fiber.Map{
		"message": "Data berhasil diupdate",
		"data":    toDTO(c, u),
	})
}

// Delete menghapus URL berdasarkan id atau kode pendek.
func Delete(c *fiber.Ctx) error {
	u, err := findURL(c.Params("id"))
	if err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return fail(c, fiber.StatusNotFound, "Data tidak ditemukan")
		}
		return fail(c, fiber.StatusInternalServerError, "Terjadi kesalahan")
	}

	if err := models.DB.Delete(&u).Error; err != nil {
		return fail(c, fiber.StatusInternalServerError, "Gagal menghapus data")
	}
	return c.JSON(fiber.Map{"message": "Data berhasil dihapus"})
}

// Redirect mengalihkan /kode ke URL asli dan menghitung jumlah klik.
func Redirect(c *fiber.Ctx) error {
	code := strings.TrimSpace(c.Params("code"))
	var u models.Url
	if err := models.DB.Where("short_code = ?", code).First(&u).Error; err != nil {
		return c.Status(fiber.StatusNotFound).Type("txt").SendString("Tautan tidak ditemukan")
	}

	models.DB.Model(&models.Url{}).
		Where("id = ?", u.ID).
		UpdateColumn("clicks", gorm.Expr("clicks + 1"))

	return c.Redirect(u.OriginalURL, fiber.StatusFound)
}

func valueOrEmpty(value *string) string {
	if value == nil {
		return ""
	}
	return *value
}
