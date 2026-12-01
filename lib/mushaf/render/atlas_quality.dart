import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'device_memory.dart';

/// Which atlas to load: 2048 (phones) or 4096 (tablets, desktops, big windows).
enum AtlasQuality { standard, high }

/// The 2048 atlas renders a page natively at about 1655 px wide
/// (1540 units × 1.075 px/unit). Screens whose short side is well above
/// that would upscale it, so they get the 4096 atlas — memory permitting
/// (64 MB of texture, ~85 MB with mipmaps).
AtlasQuality chooseAtlasQuality({
  required Size displayPhysical,
  required DeviceMemory memory,
  required bool isMobileOs,
}) {
  final shortSide = math.min(displayPhysical.width, displayPhysical.height);
  final bigScreen = shortSide >= 1500;
  if (!bigScreen || memory.lowRam) return AtlasQuality.standard;
  final ram = memory.totalMb;
  final enoughRam = ram == null ? !isMobileOs : ram >= 3800;
  return enoughRam ? AtlasQuality.high : AtlasQuality.standard;
}

/// Probes the current device and picks the atlas.
Future<AtlasQuality> detectAtlasQuality() async {
  final dispatcher = PlatformDispatcher.instance;
  var size = Size.zero;
  for (final d in dispatcher.displays) {
    if (d.size.longestSide > size.longestSide) size = d.size;
  }
  if (size.isEmpty && dispatcher.views.isNotEmpty) {
    size = dispatcher.views.first.physicalSize;
  }
  final memory = await queryDeviceMemory();
  final mobile = defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  final q = chooseAtlasQuality(
      displayPhysical: size, memory: memory, isMobileOs: mobile);
  debugPrint('Mushaf atlas: ${q.name} (display ${size.width.round()}x'
      '${size.height.round()}, ram ${memory.totalMb ?? '?'} MB'
      '${memory.lowRam ? ', low-RAM' : ''})');
  return q;
}
