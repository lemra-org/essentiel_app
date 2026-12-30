package api

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/lemra-org/essentiel_app/backend-api/internal/sheets"
)

// GetCategories handles GET /api/categories
func GetCategories(source *snapshotSource) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		// ?refresh=true bypasses the cache
		snap, err := source.get(r.Context(), r.URL.Query().Get("refresh") == "true")
		if err != nil {
			log.Printf("Error fetching categories: %v", err)
			writeUnavailable(w)
			return
		}
		writeData(w, "categories", snap.Categories)
	}
}

// GetQuestions handles GET /api/questions
func GetQuestions(source *snapshotSource) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		// ?refresh=true bypasses the cache
		snap, err := source.get(r.Context(), r.URL.Query().Get("refresh") == "true")
		if err != nil {
			log.Printf("Error fetching questions: %v", err)
			writeUnavailable(w)
			return
		}
		writeData(w, "questions", snap.Questions)
	}
}

func writeData(w http.ResponseWriter, field string, data interface{}) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "public, max-age=300")
	json.NewEncoder(w).Encode(map[string]interface{}{field: data})
}

func writeUnavailable(w http.ResponseWriter) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(http.StatusServiceUnavailable)
	json.NewEncoder(w).Encode(map[string]string{
		"error": "Unable to fetch data from source",
	})
}

// Healthz handles GET /healthz (liveness probe)
func Healthz() http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(map[string]string{
			"status": "healthy",
		})
	}
}

// Readyz handles GET /readyz (readiness probe)
func Readyz(sheetsClient sheets.Fetcher) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		// Test Google Sheets connectivity by attempting to fetch categories
		_, err := sheetsClient.FetchCategories(r.Context())

		w.Header().Set("Content-Type", "application/json; charset=utf-8")

		if err != nil {
			w.WriteHeader(http.StatusServiceUnavailable)
			json.NewEncoder(w).Encode(map[string]string{
				"status": "not ready",
			})
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(map[string]string{
			"status": "ready",
		})
	}
}
