# Architecture

## Key Concepts

### Three Version Numbers

The system tracks three distinct version numbers:

| Version | Example | Where It Lives | When It Changes |
|---------|---------|----------------|-----------------|
| **`native_version`** | `1.0.0` | App Store / Play Store binary | When native code changes |
| **`runtime_version`** | `1.0.0` | `app.config.ts` + API releases | When native dependencies change (must match between app and server) |
| **`bundle_version`** | `42` | API database (auto-incremented) | Every OTA update |

- Multiple `bundle_version`s can target the same `runtime_version`
- If you add a new native module, bump `runtime_version` → old bundles won't load on the new binary
- `bundle_version` auto-increments per `platform + runtime_version` combination

### Expo Updates Protocol (v0)

The mobile app uses `expo-updates` (free, open-source) to handle bundle downloading, caching, integrity verification, and automatic rollback. It communicates with your server using the **Expo Updates Protocol v0** — a simple JSON-over-HTTP format:

**Request** (sent by expo-updates on app launch):
```
GET /api/v1/app_releases/manifest
Headers:
  expo-platform: ios
  expo-runtime-version: 1.0.0
  expo-protocol-version: 1
```

**Response — update available** (your server):
```
HTTP 200 OK
Content-Type: application/json
expo-protocol-version: 0

{
  "id": "uuid-of-release",
  "createdAt": "2025-01-15T10:30:00Z",
  "runtimeVersion": "1.0.0",
  "launchAsset": {
    "hash": "sha256-hex-of-bundle",
    "key": "bundle-ios",
    "contentType": "application/javascript",
    "url": "https://s3.../bundle.js"
  },
  "assets": [],
  "metadata": {},
  "extra": {}
}
```

**Response — no update** (your server):
```
HTTP 204 No Content
expo-protocol-version: 0
```

The client sends `expo-protocol-version: 1` but accepts `0` in the response — your server only needs to implement the simpler v0 format.

## Components

### 1. Rails API

**Database: `app_releases` table**

| Column | Type | Description |
|--------|------|-------------|
| `id` | UUID | Primary key |
| `platform` | string enum | `ios` or `android` |
| `runtime_version` | string | e.g., `1.0.0` — which native binary this is compatible with |
| `bundle_version` | integer | Auto-incremented per platform + runtime_version |
| `release_notes` | text | Optional description of changes |
| `is_mandatory` | boolean | Whether users can skip this update (default: true) |
| `is_active` | boolean | Whether this release is available (default: true) |
| `checksum` | string | SHA-256 hex digest of the bundle file |
| `metadata` | jsonb | Extra info (filename, byte_size, content_type) |
| `published_by_id` | UUID FK | Which admin user published this |
| `bundle` | ActiveStorage | The JS bundle file, stored in S3 |

**Endpoints:**

| Method | Path | Auth | Purpose |
|--------|------|------|---------|
| `GET` | `/app_releases/manifest` | Public | expo-updates manifest (mobile app) |
| `GET` | `/app_releases/check` | Public | Simple JSON check (tooling/admin) |
| `GET` | `/app_releases` | Admin | List all releases |
| `GET` | `/app_releases/:id` | Admin | Show release details |
| `POST` | `/app_releases` | Admin | Upload new release |
| `PATCH` | `/app_releases/:id` | Admin | Toggle active/mandatory |

The **manifest** and **check** endpoints are public (no auth) because the mobile app checks for updates before the user logs in.

### 2. Mobile App

**Update flow on every app launch:**

```
App starts
    │
    ▼
expo-updates checks manifest endpoint
    │
    ├─ No update ──────► App loads normally
    │
    └─ Update available
           │
           ▼
    Show mandatory "Updating..." screen
           │
           ▼
    Download new bundle from S3
           │
           ▼
    Verify checksum
           │
           ▼
    Restart app with new code
```

**Key behaviors:**
- Update checks are **skipped in development mode** (`__DEV__`)
- The update screen is **blocking** — users cannot dismiss it
- If the download fails, the app continues with the current version
- If a new bundle crashes on first launch, `expo-updates` **automatically rolls back** to the previous working version

**Component hierarchy:**
```
<SafeAreaProvider>
  <UpdateProvider>          ← Checks for updates, shows blocking screen
    <NavigationContainer>
      <AuthProvider>
        <RootNavigator />
      </AuthProvider>
    </NavigationContainer>
  </UpdateProvider>
</SafeAreaProvider>
```

`UpdateProvider` must be the **outermost provider** (after SafeAreaProvider) so it can block the entire app UI during updates.

### 3. CLI Tool

```bash
./bin/publish-update --platform both --notes "Fixed login bug"
```

Steps:
1. Runs `npx expo export` to build JS bundles
2. Uploads the platform-specific bundle file to the API
3. API computes SHA-256 checksum, auto-increments version, stores in S3
4. Prints confirmation with the new bundle version

**Required environment variables:**
- `EXPO_PUBLIC_API_BASE_URL` — your API base URL
- `OTA_ADMIN_TOKEN` — JWT token for an admin user

## Security Considerations

- Bundle checksums (SHA-256) are verified by expo-updates after download
- Admin endpoints require authentication (JWT + admin role)
- S3 URLs are presigned with expiration (default: 1 hour)
- expo-updates protocol v0 does not include code signing — if you need signed manifests, implement protocol v1 (multipart response with signatures)

## Limitations

- **Cannot update native code** — only JS/TS changes
- **Requires a production build** — expo-updates does not run in Expo Go or dev mode
- **No differential updates** — each update downloads the full JS bundle (typically 1-5 MB)
- **No A/B testing or staged rollouts** — all active users get the same update (can be added later with rollout percentage logic)
