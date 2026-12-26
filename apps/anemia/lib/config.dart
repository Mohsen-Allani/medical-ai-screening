/// Settings of this app. Change the server with --dart-define=SERVER_URL=...
class AppConfig {
  static const serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'http://localhost:5000',
  );
}
