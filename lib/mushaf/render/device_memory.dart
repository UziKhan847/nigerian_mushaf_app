import 'device_memory_stub.dart'
    if (dart.library.io) 'device_memory_io.dart'
    if (dart.library.js_interop) 'device_memory_web.dart' as impl;

/// Total device RAM, when the platform tells us.
class DeviceMemory {
  const DeviceMemory({this.totalMb, this.lowRam = false});
  final int? totalMb;
  final bool lowRam;
}

/// Android/iOS: a tiny MethodChannel in MainActivity / AppDelegate.
/// Web: `navigator.deviceMemory` (Chromium only). Desktop: unknown.
Future<DeviceMemory> queryDeviceMemory() async {
  try {
    return await impl.queryDeviceMemory();
  } catch (_) {
    return const DeviceMemory();
  }
}
