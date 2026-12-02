// lib/common/config/env.dart

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class Env {

  // The Android emulator reaches the host machine through 10.0.2.2.
  // Provide GROTIX_API_BASE_URL at build time for a physical device or deployment.
  static const String apiBase = String.fromEnvironment(
    'GROTIX_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5100',
  );

  static const String aiApiBase = 'https://grotix-ai-api.onrender.com';
  // RabbitMQ credentials must not be embedded in the mobile app.
}
