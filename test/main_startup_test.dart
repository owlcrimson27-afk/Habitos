import 'dart:async';

import 'package:auren/main.dart' as app;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the app while local notification setup is pending', (tester) async {
    const notificationsChannel = MethodChannel('dexterous.com/flutter/local_notifications');
    final pendingInitialization = Completer<Object?>();
    notificationsChannel.setMockMethodCallHandler((call) {
      if (call.method == 'initialize') return pendingInitialization.future;
      return Future<Object?>.value();
    });

    app.main();
    await tester.pump();

    expect(find.text('AUREN'), findsOneWidget);

    pendingInitialization.complete(true);
    notificationsChannel.setMockMethodCallHandler(null);
  });
}
