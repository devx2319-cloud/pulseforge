import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Manages optional Firebase initialization so PulseForge runs 100% locally
/// out-of-the-box and seamlessly upgrades to Firebase Auth + Firestore cloud
/// sync once `flutterfire configure` generates `lib/firebase_options.dart`.
class FirebaseBootstrap {
  /// Flip to `true` after generating `lib/firebase_options.dart` and
  /// uncommenting the options line inside [initialize].
  static const bool isConfigured = false;

  static bool _initialized = false;
  static String? _lastError;

  static bool get isReady => _initialized;
  static String? get lastError => _lastError;

  static Future<void> initialize() async {
    if (!isConfigured) {
      _initialized = false;
      return;
    }
    try {
      // After running `flutterfire configure --platforms=android,web`:
      // 1. Add: import '../firebase_options.dart';
      // 2. Pass `options: DefaultFirebaseOptions.currentPlatform` below.
      await Firebase.initializeApp();
      _initialized = true;
      _lastError = null;
    } catch (e, st) {
      _initialized = false;
      _lastError = e.toString();
      debugPrint('Firebase init skipped (running local-only): $e\n$st');
    }
  }
}
