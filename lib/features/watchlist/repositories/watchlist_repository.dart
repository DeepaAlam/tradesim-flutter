import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/app_providers.dart';
import '../models/watchlist.dart';

class WatchlistRepository {
  WatchlistRepository(this._prefs);

  final SharedPreferences _prefs;

  /// Returns `null` when nothing is stored yet (first launch) or the stored
  /// data is corrupted. Corrupted data is kept under a backup key for
  /// debugging instead of being silently lost.
  WatchlistsState? load() {
    final raw = _prefs.getString(StorageKeys.watchlists);
    if (raw == null) return null;
    try {
      return WatchlistsState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (e) {
      debugPrint('WatchlistRepository: corrupted data ($e) – using defaults');
      _prefs.setString('${StorageKeys.watchlists}_corrupt', raw);
      return null;
    }
  }

  Future<void> save(WatchlistsState state) =>
      _prefs.setString(StorageKeys.watchlists, jsonEncode(state.toJson()));
}

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepository(ref.watch(sharedPreferencesProvider)),
);
