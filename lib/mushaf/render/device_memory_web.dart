import 'dart:js_interop';

import 'device_memory.dart';

// Chromium exposes an approximate, bucketed value in GB (0.25 … 8).
@JS('navigator.deviceMemory')
external JSNumber? get _deviceMemoryGb;

Future<DeviceMemory> queryDeviceMemory() async {
  final gb = _deviceMemoryGb?.toDartDouble;
  if (gb == null) return const DeviceMemory();
  return DeviceMemory(totalMb: (gb * 1024).round(), lowRam: gb < 2);
}
