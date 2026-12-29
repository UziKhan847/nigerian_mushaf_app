import 'dart:io';

import 'package:flutter/services.dart';

/// Total device RAM, when the platform tells us.
class DeviceMemory {
  const DeviceMemory({this.totalMb, this.lowRam = false});
  final int? totalMb;
  final bool lowRam;
}

const _channel = MethodChannel('nigerian_mushaf/device');

/// Android and iOS: a tiny MethodChannel in MainActivity / AppDelegate.
/// Desktop: unknown.
Future<DeviceMemory> queryDeviceMemory() async {
  if (!Platform.isAndroid && !Platform.isIOS) return const DeviceMemory();
  try {
    final m = await _channel.invokeMapMethod<String, Object?>('memory');
    final bytes = (m?['totalBytes'] as num?)?.toInt();
    return DeviceMemory(
      totalMb: bytes == null ? null : bytes ~/ (1024 * 1024),
      lowRam: m?['lowRam'] == true,
    );
  } on Exception {
    return const DeviceMemory();
  }
}
