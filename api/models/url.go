package models

import "time"

// Url menyimpan pasangan URL asli dan kode pendek.
type Url struct {
	ID          uint      `gorm:"primaryKey;autoIncrement" json:"id"`
	OriginalURL string    `gorm:"type:text;not null" json:"original_url"`
	ShortCode   string    `gorm:"type:varchar(64);not null;uniqueIndex" json:"short_code"`
	Description string    `gorm:"type:text" json:"description"`
	Clicks      uint64    `gorm:"not null;default:0" json:"clicks"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

func (Url) TableName() string {
	return "urls"
}
