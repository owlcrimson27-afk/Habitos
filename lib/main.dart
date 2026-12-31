import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AurenApp());
  unawaited(_initializeNotifications());
}

Future<void> _initializeNotifications() async {
  try {
    await NotificationService.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('No se pudieron inicializar las notificaciones locales: $error\n$stackTrace');
  }
}
