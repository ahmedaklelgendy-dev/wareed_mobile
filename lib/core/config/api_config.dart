// Backend base URL. Defaults to production (https://waridy.codex-sw.com,
// no `/api` prefix). Override per build for local work:
// `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000`
// For the Android emulator against a local backend, use http://10.0.2.2:3000.
import '../constants/api_constants.dart';

// Compatibility alias; the address is defined with the other API constants.
const apiBaseUrl = ApiConstants.baseUrl;
