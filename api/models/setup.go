package models

import (
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strings"

	"github.com/glebarez/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

// DB adalah koneksi database global yang dipakai controller.
var DB *gorm.DB

// ConnectDatabase membuka database SQLite berdasarkan environment.
func ConnectDatabase() {
	path := strings.TrimSpace(os.Getenv("DB_PATH"))
	if path == "" {
		path = "./data/shortener.db"
	}
	DB = OpenDatabase(path)
}

// OpenDatabase membuka (atau membuat) database SQLite dan menjalankan migrasi.
// Dipisahkan dari ConnectDatabase supaya bisa dipakai oleh test.
func OpenDatabase(path string) *gorm.DB {
	dsn := path
	if path != "" && path != ":memory:" && !strings.Contains(path, "?") {
		dir := filepath.Dir(path)
		if dir != "." && dir != "" {
			if err := os.MkdirAll(dir, 0o755); err != nil {
				log.Fatalf("Gagal membuat folder database: %v", err)
			}
		}
		dsn = fmt.Sprintf("%s?_pragma=busy_timeout(5000)&_pragma=journal_mode(WAL)", path)
	}

	db, err := gorm.Open(sqlite.Open(dsn), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent),
	})
	if err != nil {
		log.Fatalf("Gagal konek ke database: %v", err)
	}

	if err := db.AutoMigrate(&Url{}); err != nil {
		log.Fatalf("Gagal migrasi database: %v", err)
	}

	return db
}
