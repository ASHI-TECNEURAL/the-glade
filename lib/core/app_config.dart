import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  const AppConfig({required this.backendUrl, required this.agentsUrl});
  final String backendUrl, agentsUrl;

  static Future<AppConfig> load() async {
    await dotenv.load();
    String url(String key) {
      final raw = dotenv.env[key]?.trim() ?? '';
      final uri = Uri.tryParse(raw);
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment) {
        throw FormatException('Configure a valid $key in .env.');
      }
      return raw.replaceFirst(RegExp(r'/+$'), '');
    }

    return AppConfig(
      backendUrl: url('BACKEND_URL'),
      agentsUrl: url('AGENTS_API_URL'),
    );
  }
}
