import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../providers/app_providers.dart';
import '../models/portfolio_state.dart';

class PortfolioRepository {
  PortfolioRepository(this._prefs);

  final SharedPreferences _prefs;

  /// `null` = nothing saved yet, or the saved data is corrupted (it is
  /// backed up under a separate key rather than silently discarded).
  PortfolioState? load() {
    final raw = _prefs.getString(StorageKeys.portfolio);
    if (raw == null) return null;
    try {
      return PortfolioState.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (e) {
      debugPrint('PortfolioRepository: corrupted data ($e) – using defaults');
      _prefs.setString('${StorageKeys.portfolio}_corrupt', raw);
      return null;
    }
  }

  /// Wallet, holdings and orders are written together under one key.
  Future<void> save(PortfolioState state) =>
      _prefs.setString(StorageKeys.portfolio, jsonEncode(state.toJson()));
}

final portfolioRepositoryProvider = Provider<PortfolioRepository>(
  (ref) => PortfolioRepository(ref.watch(sharedPreferencesProvider)),
);
