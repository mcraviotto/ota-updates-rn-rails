// Adapt:
//   - Replace the config values with your project's actual values
//   - The updates.url is derived from your API base URL
//   - runtimeVersion should match what you publish to the API
//   - Bump runtimeVersion when native dependencies change

import type { ExpoConfig, ConfigContext } from 'expo/config';

const API_BASE_URL =
  process.env.EXPO_PUBLIC_API_BASE_URL || 'http://localhost:3000/api/v1';

export default ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: 'YourApp',
  slug: 'your-app',
  version: '1.0.0',
  runtimeVersion: '1.0.0',
  // ... your existing config (orientation, icon, splash, ios, android, plugins) ...
  updates: {
    url: `${API_BASE_URL}/app_releases/manifest`,
    enabled: true,
    checkAutomatically: 'ON_LOAD' as const,
    fallbackToCacheTimeout: 0,
  },
});
