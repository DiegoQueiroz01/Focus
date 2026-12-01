const apiPort = String.fromEnvironment('API_PORT', defaultValue: '8001');

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:$apiPort/api/v1/',
);
