import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences is loaded once in `main()` *before* the app starts and
/// injected here via `overrideWithValue`. That guarantees every repository
/// reads restored data synchronously, so defaults can never overwrite saved
/// data during startup.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden in main()'),
);

/// Injectable clock so order timestamps are testable.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
