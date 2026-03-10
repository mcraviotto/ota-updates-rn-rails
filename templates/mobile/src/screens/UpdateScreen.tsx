// Mandatory update screen shown while downloading an OTA update.
// Adapt: change colors, text, and styling to match your app's design.

import { View, Text, ActivityIndicator, StyleSheet } from 'react-native';

interface UpdateScreenProps {
  status: 'checking' | 'downloading' | 'restarting';
}

export default function UpdateScreen({ status }: UpdateScreenProps) {
  const messages = {
    checking: 'Checking for updates...',
    downloading: 'Downloading update...',
    restarting: 'Restarting...',
  };

  return (
    <View style={styles.container}>
      <View style={styles.card}>
        <Text style={styles.title}>Update Available</Text>
        <Text style={styles.message}>{messages[status]}</Text>
        <ActivityIndicator
          size="large"
          color="#2563eb"
          style={styles.spinner}
        />
        <Text style={styles.hint}>Please do not close the app</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: '#f8fafc',
    padding: 24,
  },
  card: {
    backgroundColor: '#ffffff',
    borderRadius: 16,
    padding: 32,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.1,
    shadowRadius: 8,
    elevation: 4,
    width: '100%',
    maxWidth: 320,
  },
  title: {
    fontSize: 20,
    fontWeight: '700',
    color: '#1e293b',
    marginBottom: 8,
    textAlign: 'center',
  },
  message: {
    fontSize: 15,
    color: '#64748b',
    marginBottom: 24,
    textAlign: 'center',
  },
  spinner: {
    marginBottom: 16,
  },
  hint: {
    fontSize: 13,
    color: '#94a3b8',
    textAlign: 'center',
  },
});
