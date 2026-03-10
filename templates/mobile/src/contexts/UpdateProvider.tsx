// OTA Update Provider
// Wraps your app and checks for updates on launch.
// Must be placed as the outermost provider (after SafeAreaProvider).
//
// Adapt:
//   - Change the UpdateScreen import path to match your project
//   - Optionally add error handling UI (retry button, etc.)

import { useEffect, useState } from 'react';
import type { ReactNode } from 'react';
import * as Updates from 'expo-updates';
import UpdateScreen from '../screens/UpdateScreen';

type UpdateStatus = 'idle' | 'checking' | 'downloading' | 'restarting';

interface UpdateProviderProps {
  children: ReactNode;
}

export function UpdateProvider({ children }: UpdateProviderProps) {
  const [status, setStatus] = useState<UpdateStatus>('checking');

  useEffect(() => {
    checkForUpdate();
  }, []);

  async function checkForUpdate() {
    // Skip update checks in development mode
    if (__DEV__) {
      setStatus('idle');
      return;
    }

    try {
      setStatus('checking');
      const checkResult = await Updates.checkForUpdateAsync();

      if (!checkResult.isAvailable) {
        setStatus('idle');
        return;
      }

      setStatus('downloading');
      await Updates.fetchUpdateAsync();

      setStatus('restarting');
      await Updates.reloadAsync();
    } catch {
      // Update check or download failed — continue with current version
      setStatus('idle');
    }
  }

  if (status !== 'idle') {
    const screenStatus = status as 'checking' | 'downloading' | 'restarting';
    return <UpdateScreen status={screenStatus} />;
  }

  return <>{children}</>;
}
