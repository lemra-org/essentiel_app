package api

import (
	"sync"

	"github.com/lemra-org/essentiel_app/backend-api/internal/cache"
)

// orderedStore stops a slow fetch from overwriting the cached result of a fetch
// that started after it. It covers a single server instance.
type orderedStore struct {
	mu      sync.Mutex
	started uint64
	stored  uint64
}

// begin must be called before fetching; its result is passed to set
func (s *orderedStore) begin() uint64 {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.started++
	return s.started
}

// set caches value unless a later fetch has already been cached
func (s *orderedStore) set(seq uint64, c *cache.Cache, key string, value interface{}) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if seq < s.stored {
		return
	}
	s.stored = seq
	c.Set(key, value)
}
