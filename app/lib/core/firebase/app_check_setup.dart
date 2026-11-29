import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Debug token registered on sipho-staging.
///
/// It is a credential. The repository is public, so it is never written in
/// source. Pass it with `--dart-define=APP_CHECK_DEBUG_TOKEN=<uuid>` (the
/// local launch config). Without it, the debug provider invents a new token
/// on each install, and Firebase AI rejects the device.
///
/// Release builds ignore it and use Play Integrity / DeviceCheck.
const kDevAppCheckDebugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

/// `flutter run --dart-define=APP_CHECK_REAL=true` exercises the real
/// providers from a debug build.
const bool kAppCheckRealProviders = bool.fromEnvironment('APP_CHECK_REAL');

const _channel = MethodChannel('com.cargonomade.sipho/app_check_debug');

bool get usesAppCheckDebugProvider => kDebugMode && !kAppCheckRealProviders;

/// Call immediately after [Firebase.initializeApp], before other Firebase use.
Future<void> activateAppCheck() async {
  final debug = usesAppCheckDebugProvider;
  if (debug && kDevAppCheckDebugToken.isNotEmpty) {
    try {
      await _channel.invokeMethod<void>(
        'seedDebugToken',
        kDevAppCheckDebugToken,
      );
    } catch (error) {
      debugPrint('[AppCheck] could not seed the debug token: $error');
    }
  }
  await FirebaseAppCheck.instance.activate(
    androidProvider:
        debug ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    appleProvider:
        debug ? AppleProvider.debug : AppleProvider.deviceCheck,
  );
}
