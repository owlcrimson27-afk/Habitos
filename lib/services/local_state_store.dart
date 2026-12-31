import 'package:flutter/services.dart';

abstract interface class LocalStateStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class PlatformLocalStateStore implements LocalStateStore {
  static const _channel = MethodChannel('com.auren.app/local_storage');

  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');

  @override
  Future<void> write(String value) => _channel.invokeMethod<void>('write', value);

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}
