import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class AppSettings {
  String server;
  String database;
  bool windowsAuth;
  String username;
  String password;

  AppSettings({
    this.server = 'localhost',
    this.database = 'ApplicationTracker',
    this.windowsAuth = true,
    this.username = '',
    this.password = '',
  });

  Map<String, dynamic> toJson() => {
    'server': server,
    'database': database,
    'windowsAuth': windowsAuth,
    'username': username,
    'password': password,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    server: json['server']?.toString() ?? 'localhost',
    database: json['database']?.toString() ?? 'ApplicationTracker',
    windowsAuth: json['windowsAuth'] ?? true,
    username: json['username']?.toString() ?? '',
    password: json['password']?.toString() ?? '',
  );

  static Future<File> get _file async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/settings.json');
  }

  static Future<AppSettings> load() async {
    try {
      final file = await _file;
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.trim().isNotEmpty) {
          final data = jsonDecode(content);
          if (data is Map<String, dynamic>) {
            return AppSettings.fromJson(data);
          }
        }
      }
    } catch (_) {}
    return AppSettings();
  }

  Future<void> save() async {
    try {
      final file = await _file;
      await file.writeAsString(jsonEncode(toJson()));
    } catch (_) {}
  }

  String get connectionString {
    if (windowsAuth) {
      return 'Server=$server;Database=$database;Trusted_Connection=True;TrustServerCertificate=True;';
    } else {
      return 'Server=$server;Database=$database;User Id=$username;Password=$password;TrustServerCertificate=True;';
    }
  }
}
