import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';

import 'device_input_defaults_stub.dart'
    if (dart.library.js_interop) 'device_input_defaults_web.dart';

/// Returns true on iPad (native iPadOS or Safari on iPadOS) or tablet-sized
/// viewports so the session input step defaults to the Pencil scratchpad.
bool shouldDefaultToPencil(BuildContext context) {
  if (kIsWeb && isWebIpadUserAgent()) {
    return true;
  }
  final shortest = MediaQuery.sizeOf(context).shortestSide;
  if (defaultTargetPlatform == TargetPlatform.iOS && shortest >= 600) {
    return true;
  }
  return shortest >= 600;
}
