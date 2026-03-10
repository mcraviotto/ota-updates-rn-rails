# Implementation Guide

Step-by-step instructions for adding OTA updates to a React Native (Expo) + Rails project.

## Prerequisites

Before starting, ensure you have:

- [ ] A Rails API with PostgreSQL and UUID primary keys
- [ ] ActiveStorage configured with S3 (or compatible) storage
- [ ] Pundit for authorization (or adapt the policy template)
- [ ] A React Native app built with Expo (SDK 50+)
- [ ] An admin role in your user model

---

## Part 1: Rails API

### Step 1: Create the migration

Copy `templates/api/migration/create_app_releases.rb` to your `db/migrate/` directory with a proper timestamp.

```bash
cp templates/api/migration/create_app_releases.rb \
   your-api/db/migrate/$(date +%Y%m%d%H%M%S)_create_app_releases.rb
```

**Adapt if needed:**
- If your users table isn't called `users`, update the foreign key reference
- If you don't use UUID primary keys, change `id: :uuid` and `type: :uuid`

Run the migration:
```bash
bin/rails db:migrate
RAILS_ENV=test bin/rails db:migrate
```

### Step 2: Add the model

Copy `templates/api/model/app_release.rb` to `app/models/`.

The model includes:
- Platform enum (`ios`, `android`)
- Validations (presence, uniqueness scoped to platform + runtime)
- Scopes (`active`, `for_platform`, `for_runtime`)
- `latest_for(platform, runtime_version)` — used by the check/manifest endpoints
- `next_bundle_version(platform, runtime_version)` — used by the publish service
- `download_url` — generates a presigned S3 URL

### Step 3: Add serializers

Copy both files from `templates/api/serializer/` to `app/serializers/`.

- `AppReleaseSerializer` — full details for admin endpoints
- `AppReleaseCheckSerializer` — minimal response for the public check endpoint

**Adapt:** If your user summary serializer has a different name, update the `belongs_to` in `AppReleaseSerializer`.

### Step 4: Add the policy

Copy `templates/api/policy/app_release_policy.rb` to `app/policies/`.

Default: admin-only for all CRUD actions. Adapt to your authorization model.

### Step 5: Add the publish service

Copy `templates/api/service/publish_service.rb` to `app/services/app_releases/`.

Create the directory first:
```bash
mkdir -p app/services/app_releases
```

The service handles:
- Input validation
- SHA-256 checksum computation
- Auto-incrementing `bundle_version`
- Attaching the bundle file via ActiveStorage
- Storing metadata (filename, size, content type)

**Adapt:** If your base service class has a different name or interface, update the inheritance.

### Step 6: Add the controller

Copy `templates/api/controller/app_releases_controller.rb` to `app/controllers/api/v1/` (or wherever your API controllers live).

Key design decisions in the controller:
- `check` and `manifest` actions skip authentication (public endpoints)
- `manifest` reads `expo-platform` and `expo-runtime-version` from request headers
- `manifest` returns the expo-updates protocol v0 format
- All other actions require admin authorization via Pundit

**Adapt:**
- Update the module namespace to match your project
- Update the base controller class name if different
- If you use a different pagination gem, update `pagination_meta`

### Step 7: Add routes

Add to your `config/routes.rb` inside your API namespace:

```ruby
resources :app_releases, only: %i[index show create update] do
  collection do
    get :check
    get :manifest
  end
end
```

### Step 8: Verify

```bash
bundle exec rubocop        # Should pass
bundle exec rspec           # Should pass
bin/rails routes | grep app_releases  # Should show 6 routes
```

---

## Part 2: Mobile App

### Step 1: Install expo-updates

```bash
npx expo install expo-updates
```

### Step 2: Configure app config

If you have `app.json`, convert it to `app.config.ts` (see template). The key additions:

```ts
{
  runtimeVersion: '1.0.0',
  updates: {
    url: `${API_BASE_URL}/app_releases/manifest`,
    enabled: true,
    checkAutomatically: 'ON_LOAD',
    fallbackToCacheTimeout: 0,
  },
}
```

**Important:** `runtimeVersion` must match what you pass as `runtime_version` when publishing updates. Bump it when native dependencies change.

### Step 3: Add UpdateScreen

Copy `templates/mobile/src/screens/UpdateScreen.tsx` to your screens directory.

This is a simple blocking screen with a spinner and status message. Customize the styling to match your app's design language.

### Step 4: Add UpdateProvider

Copy `templates/mobile/src/contexts/UpdateProvider.tsx` to your contexts directory.

The provider:
- Skips checks in `__DEV__` mode
- Calls `Updates.checkForUpdateAsync()` on mount
- If update available: shows UpdateScreen → downloads → restarts
- If check fails: continues normally (no crash)

### Step 5: Wrap your app

In `App.tsx`, add `UpdateProvider` as the **outermost provider** (after SafeAreaProvider):

```tsx
<SafeAreaProvider>
  <UpdateProvider>
    {/* ...rest of your app... */}
  </UpdateProvider>
</SafeAreaProvider>
```

### Step 6: Verify

```bash
npx tsc --noEmit    # TypeScript should pass
npm test             # Tests should pass
```

**Note:** OTA updates only work in production builds, not in Expo Go or dev mode. To test, create a development build with `npx expo run:ios` or use EAS Build.

---

## Part 3: CLI Tool

### Step 1: Add the publish script

Copy `templates/mobile/bin/publish-update` to your mobile project's `bin/` directory:

```bash
mkdir -p bin
cp templates/mobile/bin/publish-update bin/
chmod +x bin/publish-update
```

### Step 2: Configure environment

Add to your `.env`:

```bash
# Already exists:
EXPO_PUBLIC_API_BASE_URL=https://your-api.com/api/v1

# New — JWT token for an admin user:
OTA_ADMIN_TOKEN=eyJhbGciOi...
```

To generate the admin token:
```bash
curl -X POST https://your-api.com/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@example.com","password":"your-password"}'
```

### Step 3: Publish your first update

```bash
./bin/publish-update --platform both --notes "First OTA release"
```

---

## Part 4: Testing the Full Cycle

### 1. Create a production build

```bash
# Using EAS Build:
eas build --platform ios --profile production

# Or locally:
npx expo run:ios --configuration Release
```

### 2. Install and open the app

Install the production build on a device or simulator. Open it — it should load normally (no updates available yet).

### 3. Make a code change

Change something visible (e.g., a screen title or button color).

### 4. Publish the update

```bash
./bin/publish-update --platform ios --notes "Changed button color"
```

### 5. Reopen the app

Close and reopen the app. You should see:
1. The "Updating..." screen appears
2. Bundle downloads
3. App restarts automatically
4. Your change is visible

### 6. Verify via API

```bash
# Check the latest release:
curl https://your-api.com/api/v1/app_releases/check?platform=ios&runtime_version=1.0.0

# List all releases (admin):
curl -H "Authorization: Bearer $ADMIN_TOKEN" \
  https://your-api.com/api/v1/app_releases
```

---

## Maintenance

### Bumping runtime version

When you add a new native module or update Expo SDK:

1. Update `runtimeVersion` in `app.config.ts` (e.g., `1.0.0` → `1.1.0`)
2. Create a new native build and submit to stores
3. Future OTA updates target the new `runtime_version`
4. Old builds on `1.0.0` won't receive updates meant for `1.1.0`

### Disabling a bad update

```bash
curl -X PATCH https://your-api.com/api/v1/app_releases/RELEASE_UUID \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"app_release": {"is_active": false}}'
```

This immediately stops the update from being served. Users who already downloaded it will still have it, but `expo-updates` will roll back if it crashes on first launch.

### Monitoring

The `metadata` jsonb column stores bundle file info. You can extend it to track:
- Download counts
- Error rates
- Rollback events
- Device/OS distribution
