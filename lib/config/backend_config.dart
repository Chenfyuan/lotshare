class BackendConfig {
  static const String baseUrl = String.fromEnvironment(
    'METRO_API_BASE',
    //defaultValue: 'http://10.0.2.2:8081',
    defaultValue: 'http://192.168.101.47:8081'
  );
}
