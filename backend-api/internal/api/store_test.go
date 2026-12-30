package api

import (
	"testing"
	"time"

	"github.com/lemra-org/essentiel_app/backend-api/internal/cache"
)

func TestOrderedStore_SlowFetchDoesNotOverwriteNewerOne(t *testing.T) {
	c := cache.New(time.Minute, "")
	var s orderedStore

	older := s.begin()
	newer := s.begin()
	s.set(newer, c, "key", "new")
	s.set(older, c, "key", "old")

	if got, _ := c.Get("key"); got != "new" {
		t.Errorf("cached value = %v, want new", got)
	}
}
