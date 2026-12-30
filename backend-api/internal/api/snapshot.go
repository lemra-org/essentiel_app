package api

import (
	"context"
	"encoding/json"

	"github.com/lemra-org/essentiel_app/backend-api/internal/cache"
	"github.com/lemra-org/essentiel_app/backend-api/internal/sheets"
)

const snapshotKey = "snapshot"

// snapshot holds categories and questions read together. They are cached as one
// value, so that a partly failed refresh cannot leave them out of step.
type snapshot struct {
	Categories []sheets.Category `json:"categories"`
	Questions  []sheets.Question `json:"questions"`
}

// snapshotSource serves snapshots to all the data endpoints
type snapshotSource struct {
	client sheets.Fetcher
	cache  *cache.Cache
	store  orderedStore
}

func newSnapshotSource(client sheets.Fetcher, c *cache.Cache) *snapshotSource {
	return &snapshotSource{client: client, cache: c}
}

// get returns the cached snapshot, or reads a new one on a miss or forced refresh
func (s *snapshotSource) get(ctx context.Context, forceRefresh bool) (snapshot, error) {
	if !forceRefresh {
		if cached, found := s.cache.Get(snapshotKey); found {
			if snap, ok := decodeSnapshot(cached); ok {
				return snap, nil
			}
		}
	}

	seq := s.store.begin()
	categories, err := s.client.FetchCategories(ctx)
	if err != nil {
		return snapshot{}, err
	}
	questions, err := s.client.FetchQuestions(ctx)
	if err != nil {
		return snapshot{}, err
	}

	snap := snapshot{Categories: categories, Questions: questions}
	s.store.set(seq, s.cache, snapshotKey, snap)
	return snap, nil
}

// decodeSnapshot handles both cache backends: the in-memory one returns the
// value as stored, Redis returns generic decoded JSON
func decodeSnapshot(cached interface{}) (snapshot, bool) {
	if snap, ok := cached.(snapshot); ok {
		return snap, true
	}
	var snap snapshot
	data, err := json.Marshal(cached)
	if err != nil || json.Unmarshal(data, &snap) != nil {
		return snapshot{}, false
	}
	return snap, true
}
