# Self-Hosted OTA Updates for React Native (Expo) + Rails

A complete, reusable implementation guide for adding **Over-The-Air (OTA) updates** to a React Native (Expo) mobile app backed by a Ruby on Rails API. Zero third-party fees.

## What This Is

A ready-to-implement pattern for shipping mobile app updates **instantly** — without going through App Store or Play Store review. It uses `expo-updates` (free, open-source) for the native bundle-swapping infrastructure, pointed at your own Rails API as a custom update server.

## The Problem

Every mobile app change — even a one-line bug fix — requires:

1. Building a new native binary (IPA/APK)
2. Submitting to App Store / Play Store for review
3. Waiting for approval (hours to days)
4. Hoping users actually update

Platforms like CodePush or EAS Update solve this but charge recurring fees.

## The Solution

React Native apps are a **JS bundle running on a native shell**. You can swap the JS bundle at runtime without a store release. This repo provides everything you need to build that:

| Component | What It Does |
|-----------|-------------|
| **Rails API** | Stores releases in S3, serves expo-updates manifest, admin CRUD |
| **Mobile App** | Checks for updates on launch, mandatory update screen, auto-restart |
| **CLI Tool** | One command to build + publish an update |

## How It Works

```
Developer                    API Server                 Mobile App
    |                            |                          |
    |  1. bin/publish-update     |                          |
    |  (build JS + upload)       |                          |
    |--------------------------->|                          |
    |                            |  2. Store bundle in S3   |
    |                            |  3. Save release record  |
    |                            |                          |
    |                            |  4. App launches         |
    |                            |<-------------------------|
    |                            |  GET /manifest           |
    |                            |                          |
    |                            |  5. Return update info   |
    |                            |------------------------->|
    |                            |                          |
    |                            |  6. Download bundle      |
    |                            |<-------------------------|
    |                            |  7. Serve from S3        |
    |                            |------------------------->|
    |                            |                          |
    |                            |  8. Restart with         |
    |                            |     new code             |
```

## What Can Be Delivered via OTA vs Store Release

| Change Type | Delivery |
|---|---|
| Bug fixes in JS/TS code | **OTA (instant)** |
| New screens or features (JS only) | **OTA (instant)** |
| Style/layout changes | **OTA (instant)** |
| API integration changes | **OTA (instant)** |
| Adding a new native module | Store release |
| Updating React Native version | Store release |
| Changing app permissions | Store release |
| Changing app icon/splash | Store release |

## Repository Structure

```
├── README.md                          # This file
├── docs/
│   ├── architecture.md                # Technical architecture & key concepts
│   └── implementation-guide.md        # Step-by-step implementation instructions
└── templates/
    ├── api/                           # Rails API templates
    │   ├── migration/
    │   │   └── create_app_releases.rb
    │   ├── model/
    │   │   └── app_release.rb
    │   ├── controller/
    │   │   └── app_releases_controller.rb
    │   ├── service/
    │   │   └── publish_service.rb
    │   ├── serializer/
    │   │   ├── app_release_serializer.rb
    │   │   └── app_release_check_serializer.rb
    │   ├── policy/
    │   │   └── app_release_policy.rb
    │   └── spec/
    │       ├── app_release_model_spec.rb
    │       ├── app_release_policy_spec.rb
    │       ├── publish_service_spec.rb
    │       └── app_releases_request_spec.rb
    └── mobile/                        # React Native (Expo) templates
        ├── app.config.ts
        ├── src/
        │   ├── contexts/
        │   │   └── UpdateProvider.tsx
        │   └── screens/
        │       └── UpdateScreen.tsx
        └── bin/
            └── publish-update
```

## Quick Start

1. Read **[Architecture](docs/architecture.md)** to understand the key concepts
2. Follow **[Implementation Guide](docs/implementation-guide.md)** step by step
3. Copy templates from `templates/` into your project, adapting to your conventions

## Prerequisites

- **Rails API** with PostgreSQL, ActiveStorage + S3, Pundit authorization
- **React Native app** built with Expo (SDK 50+)
- An S3 bucket (or compatible storage) already configured

## Cost

**Zero ongoing fees.** Uses your existing S3 bucket and Rails API server.
