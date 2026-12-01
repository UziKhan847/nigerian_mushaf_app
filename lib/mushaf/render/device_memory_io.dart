import 'dart:io';

import 'package:flutter/services.dart';

import 'device_memory.dart';

const _channel = MethodChannel('nigerian_mushaf/device');

Future<DeviceMemory> queryDeviceMemory() async {
  if (!Platform.isAndroid && !Platform.isIOS) return const DeviceMemory();
  final m = await _channel.invokeMapMethod<String, Object?>('memory');
  if (m == null) return const DeviceMemory();
  final bytes = (m['totalBytes'] as num?)?.toInt();
  return DeviceMemory(
    totalMb: bytes == null ? null : bytes ~/ (1024 * 1024),
    lowRam: m['lowRam'] == true,
  );
}
