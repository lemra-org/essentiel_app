# Web API Contract: Flutter Web Deployment

**Feature**: [../spec.md](../spec.md)  
**Plan**: [../plan.md](../plan.md)  
**Date**: 2026-05-22

## Overview

This document defines the public interface contracts for the Essentiel web application. These contracts describe how users and external systems interact with the web app.

---

## Web Routes

The web app is a **single-page application (SPA)** with hash-based routing.

### Base URL

```text
Production: https://lemra-org.github.io/essentiel_app/
Development: http://localhost:<port>/
```

### Route Table

| Route | Description | State |
|-------|-------------|-------|
| `/#/` | Main game screen (default) | Card display, shuffle, filters |
| `/#/about` | About screen | App info, version, credits |

**Routing Strategy**: Hash-based (`#/`) to support GitHub Pages static hosting without server-side configuration.

**Deep Linking**: All routes support direct URL access and browser back/forward navigation.

---

## Browser Local Storage

The web app uses browser `localStorage` (via Flutter's `shared_preferences` package) to persist user preferences.

### Storage Keys

| Key | Type | Description | Example Value |
|-----|------|-------------|---------------|
| `flutter.CATEGORY_FILTER_PREF_KEY` | JSON Array | Selected category filters | `["Famille","Parent - Enfant"]` |
| `flutter.shared_preferences_first_launch` | Boolean | First launch flag | `false` |

**Key Prefix**: All keys prefixed with `flutter.` by `shared_preferences` package to prevent collisions.

**Storage Limit**: 5MB per origin (lemra-org.github.io)

**Persistence**:
- Data survives browser restarts
- Data lost on browser cache clear
- Each origin (domain:port) has separate storage

### Data Format

**Category Filter Preference**:
```json
{
  "flutter.CATEGORY_FILTER_PREF_KEY": "[\"Famille\",\"Parent - Enfant\",\"Couple\"]"
}
```

**Validation**:
- Categories must exist in loaded category list
- Invalid categories silently filtered on load
- Empty array treated as "all categories selected"

---

## Progressive Web App (PWA) Manifest

The web app includes a PWA manifest for installability and offline support.

### Manifest Location

```text
/web/manifest.json
```

### Required Fields

```json
{
  "name": "Essentiel - Questions pour Partages",
  "short_name": "Essentiel",
  "description": "Jeu de cartes de questions pour groupes de partage Essentiel",
  "start_url": "/essentiel_app/",
  "display": "standalone",
  "background_color": "#FFFFFF",
  "theme_color": "#009688",
  "orientation": "any",
  "icons": [
    {
      "src": "icons/icon-192.png",
      "sizes": "192x192",
      "type": "image/png",
      "purpose": "any maskable"
    },
    {
      "src": "icons/icon-512.png",
      "sizes": "512x512",
      "type": "image/png",
      "purpose": "any maskable"
    }
  ]
}
```

**Icon Requirements**:
- 192x192px (minimum for installability)
- 512x512px (recommended for splash screen)
- PNG format with transparency
- Square aspect ratio

**Display Mode**: `standalone` (hides browser UI when installed)

---

## Service Worker API

Flutter no longer generates a service worker for offline use. The app has its own.

### Service Worker Location

```text
/offline_worker.js (web/offline_worker.js, registered by web/index.html)
```

The build also contains a `/flutter_service_worker.js`, whose only purpose is to remove the worker
that earlier versions installed. Both must be served without HTTP caching (see `nginx.conf`).

### Caching Strategy

- **App files and fonts**: network-first, revalidated with the server. The saved copy is used when
  the network fails, takes more than 4 seconds, or answers with an error or an unexpected HTML page
- **API requests** (`/api/`): never cached by the worker; the app saves the card list itself
- **Cache name**: `essentiel-v1`, the same across releases; files are replaced as they are loaded

### Offline Behavior

| Resource | Online | Offline |
|----------|--------|---------|
| App, rendering engine, fonts, images | From the server | Saved copy, after one online visit |
| Card data | From the API | Last saved list, or the one bundled with the app, with a banner |

The rendering engine is only available offline when the app is built with `--no-web-resources-cdn`.

### Update Mechanism

A new release is picked up on the next visit with a network. There is no update notification.

---

## External API Dependencies

### Backend API (Essentiel Data Service)

**Base URL**: Configured via environment

Environments:
- Development: `http://localhost:8080` (local backend via `go run` or Docker)
- Docker Compose: `http://backend-api:8080` (when using docker-compose.yml from repo root)
- Production: `https://api.essentiel.app` or `https://api.essentiel.soro.io` (backend will be deployed to one of these URLs)

**Authentication**: None required (public read-only endpoints)

**Endpoints**:

#### GET /api/categories

Fetch all question categories.

**Request**:
```http
GET /api/categories HTTP/1.1
Host: api.essentiel.app
Origin: https://lemra-org.github.io
```

**Response** (200 OK):
```json
{
  "categories": [
    {
      "name": "Famille",
      "color": "#FF9800"
    },
    {
      "name": "Parent - Enfant",
      "color": "#9C27B0"
    },
    {
      "name": "Couple",
      "color": "#E91E63"
    }
  ]
}
```

**Fields**:
- `name` (string, required): Category display name
- `color` (string, required): Hex color code with `#` prefix

#### GET /api/questions

Fetch all question cards.

**Request**:
```http
GET /api/questions HTTP/1.1
Host: api.essentiel.app
Origin: https://lemra-org.github.io
```

**Response** (200 OK):
```json
{
  "questions": [
    {
      "question": "Quelle est ta plus grande fierté cette année?",
      "category": "Famille",
      "forCouples": false,
      "forFamilies": true
    },
    {
      "question": "Qu'est-ce qui te fait te sentir aimé(e)?",
      "category": "Couple",
      "forCouples": true,
      "forFamilies": false
    }
  ]
}
```

**Fields**:
- `question` (string, required): Question text
- `category` (string, required): Category name (must match a category from `/api/categories`)
- `forCouples` (boolean, required): Card suitable for couples
- `forFamilies` (boolean, required): Card suitable for families

**Client-Side Derived Fields** (not in API response):
- `isForParentChild`: Derived by checking if `category == "Parent - Enfant"`
- `isForInternalMood`: Derived by checking if question contains "météo" (case-insensitive)

**CORS Headers**: Backend must include appropriate CORS headers:

Development:
```http
Access-Control-Allow-Origin: http://localhost:* (any localhost port)
Access-Control-Allow-Methods: GET, OPTIONS
Access-Control-Allow-Headers: Content-Type
```

Production:
```http
Access-Control-Allow-Origin: https://lemra-org.github.io
Access-Control-Allow-Methods: GET, OPTIONS
Access-Control-Allow-Headers: Content-Type
```

**Rate Limits**: Backend-defined (recommend 100 requests/minute per IP)

**Caching Headers**: Recommended to reduce backend load:

```http
Cache-Control: public, max-age=300, stale-while-revalidate=600
```

This allows browsers to cache responses for 5 minutes, reducing API calls.

**Error Handling**:

| Status Code | Meaning | Client Action |
|-------------|---------|---------------|
| 200 OK | Success | Parse and use data |
| 404 Not Found | Endpoint not found | Show error, use cached data if available |
| 429 Too Many Requests | Rate limit exceeded | Retry after delay, use cached data |
| 500 Internal Server Error | Backend error | Show error, use cached data if available |
| 503 Service Unavailable | Backend down | Show "service unavailable" message, use cache |
| Network error | No connection | Show "no connection" message, use cache |

**Fallback Strategy**: Web app should cache API responses in localStorage and use cached data when API is unreachable.

---

## Browser Compatibility Requirements

### Minimum Browser Versions

| Browser | Minimum Version | Released |
|---------|-----------------|----------|
| Chrome | 120 | Dec 2023 |
| Firefox | 121 | Dec 2023 |
| Safari | 17.2 | Dec 2023 |
| Edge | 120 | Dec 2023 |

**Policy**: Last 2 major versions as of 2026-05-22

**Required Web APIs**:
- ES6 modules
- WebAssembly (for `--wasm` builds)
- Service Workers (for PWA/offline)
- localStorage (for preferences)
- Fetch API (for network requests)
- CSS Grid/Flexbox (for layout)

**Optional Web APIs** (progressive enhancement):
- DeviceMotionEvent (for shake gesture on mobile browsers)
- Clipboard API (for potential share feature)
- Vibration API (for haptic feedback)

---

## Performance Budgets

### Load Performance

| Metric | Target | Measurement |
|--------|--------|-------------|
| First Contentful Paint (FCP) | <1.8s | Lighthouse |
| Largest Contentful Paint (LCP) | <2.5s | Lighthouse |
| Time to Interactive (TTI) | <3.8s | Lighthouse |
| Total Bundle Size | <2MB | `flutter build web --analyze-size` |
| Image Assets | <500KB total | Asset audit |

**Test Conditions**: Simulated broadband (10 Mbps down, 1 Mbps up), desktop CPU 4x slowdown

### Runtime Performance

| Metric | Target | Measurement |
|--------|--------|-------------|
| Frame rate | 60 FPS | Chrome DevTools Performance |
| Interaction latency | <100ms | Manual testing |
| Memory usage | <50MB | Chrome Task Manager |

---

## Security Considerations

### Content Security Policy (CSP)

Recommended CSP headers for GitHub Pages (set via meta tag in `index.html`):

```html
<meta http-equiv="Content-Security-Policy" 
      content="default-src 'self'; 
               script-src 'self' 'unsafe-inline' 'unsafe-eval'; 
               style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; 
               font-src 'self' https://fonts.gstatic.com; 
               img-src 'self' data:; 
               connect-src 'self' https://sheets.googleapis.com;">
```

**Note**: Flutter web requires `unsafe-inline` and `unsafe-eval` for dart2js compiled code. WebAssembly builds may tighten these restrictions.

### Credential Exposure

**Web builds** (zero credentials):
- No Google Sheets credentials embedded
- No API keys embedded
- Only backend API URL (public information)
- Backend handles all authentication server-side
- Clean security boundary between client and data source

**Mobile builds**:
- Service Account credentials embedded in compiled binaries (not readable by users)
- Follows Google's recommended practices
- Can optionally migrate to backend API for consistency

---

## Accessibility Contracts

### Keyboard Navigation

| Action | Keyboard Shortcut |
|--------|------------------|
| Shuffle cards | `Space` or `Enter` (when shuffle button focused) |
| Open menu | `Tab` to menu button, `Enter` to activate |
| Navigate menu items | `Arrow Up/Down` |
| Close menu | `Escape` |
| Flip card | `Enter` or `Space` (when card focused) |

### Screen Reader Support

- Semantic HTML structure (headings, landmarks)
- ARIA labels for icon-only buttons
- Focus indicators for all interactive elements
- Card content announced on flip

### Touch Target Sizes

- Minimum: 48x48 CSS pixels (WCAG 2.1 Level AAA)
- Menu items: 56px height (Material Design spec)
- Card flip area: Full card height (30% of viewport)

---

## Versioning & Compatibility

### Web App Version

Version embedded in `index.html` as `serviceWorkerVersion` parameter:

```html
<script>
  var serviceWorkerVersion = '{{FLUTTER_BUILD_NUMBER}}';
</script>
```

**Source**: Derived from git tag/commit hash in CI/CD pipeline

### Breaking Changes Policy

- **URL structure**: No changes to route paths without migration notice
- **localStorage keys**: No changes to key names without migration code
- **PWA manifest**: Changes require user reinstallation notice
- **Service worker**: Auto-updates on next app launch

---

## Testing Contracts

### Required Test Scenarios

1. **Offline functionality**: Load app, disconnect network, verify cached cards display
2. **localStorage limits**: Fill localStorage to 5MB, verify graceful degradation
3. **Browser compatibility**: Test on minimum browser versions (Chrome 120, Firefox 121, Safari 17.2, Edge 120)
4. **Responsive breakpoints**: Test at 320px, 600px, 840px, 1200px, 3840px widths
5. **PWA installation**: Verify install prompt, installed app behavior
6. **Service worker updates**: Deploy new version, verify update notification

### Performance Testing

- Lighthouse CI: Minimum score 90 for Performance, Accessibility, Best Practices, SEO
- Core Web Vitals: Must pass all thresholds (LCP <2.5s, FID <100ms, CLS <0.1)

---

## Summary

This web API contract defines:
- ✅ Routes: Single-page app with hash-based routing
- ✅ Storage: localStorage keys for user preferences
- ✅ PWA: Manifest and service worker for offline support
- ✅ External APIs: Google Sheets API with API key authentication
- ✅ Browser requirements: Last 2 major versions of modern browsers
- ✅ Performance: Load <5s, 60 FPS runtime
- ✅ Security: CSP, API key restrictions, no Service Account exposure
- ✅ Accessibility: Keyboard navigation, screen reader support, touch targets

**No breaking changes** to existing mobile app. Web deployment adds new surface area without modifying mobile behavior.
