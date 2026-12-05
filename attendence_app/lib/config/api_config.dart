class ApiConfig {
  /// Base URL of the `attendance_backend_flask` API server.
  ///
  /// Defaults to the host LAN IP for physical phones. Override at build/run time:
  /// - Android Emulator: `--dart-define=API_BASE_URL=http://10.0.2.2:5000`
  /// - Web / Desktop / iOS Simulator: `--dart-define=API_BASE_URL=http://localhost:5000`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.2:5000',
  );

  static const Duration requestTimeout = Duration(seconds: 30);
}
