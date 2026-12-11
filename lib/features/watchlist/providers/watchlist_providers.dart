import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/stock_catalog.dart';
import '../../../core/utils/id_generator.dart';
import '../models/watchlist.dart';
import '../repositories/watchlist_repository.dart';

enum AddStockResult { added, duplicate, unknownSymbol, watchlistNotFound }

class WatchlistException implements Exception {
  const WatchlistException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Owns all watchlists. Every mutation produces a new immutable state and
/// is persisted immediately.
class WatchlistsNotifier extends Notifier<WatchlistsState> {
  static const int maxNameLength = 24;

  late WatchlistRepository _repo;

  @override
  WatchlistsState build() {
    _repo = ref.watch(watchlistRepositoryProvider);
    return _repo.load() ?? _defaultState();
  }

  /// First launch: one starter watchlist so the screen isn't blank.
  WatchlistsState _defaultState() {
    final w = Watchlist(
      id: IdGenerator.next('wl'),
      name: 'My Watchlist',
      symbols: const ['RELIANCE', 'TCS', 'HDFCBANK', 'INFY'],
    );
    return WatchlistsState(watchlists: [w], selectedId: w.id);
  }

  void _commit(WatchlistsState next) {
    state = next;
    _repo.save(next);
  }

  /// Returns an error message, or null when [name] is acceptable.
  String? validateName(String name, {String? excludeId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Name cannot be empty';
    if (trimmed.length > maxNameLength) return 'Max $maxNameLength characters';
    final clash = state.watchlists.any(
      (w) => w.id != excludeId && w.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (clash) return 'A watchlist with this name already exists';
    return null;
  }

  /// Creates and selects a new watchlist. Returns its id.
  String create(String name) {
    final error = validateName(name);
    if (error != null) throw WatchlistException(error);
    final w = Watchlist(id: IdGenerator.next('wl'), name: name.trim());
    _commit(state.copyWith(watchlists: [...state.watchlists, w], selectedId: w.id));
    return w.id;
  }

  void rename(String id, String name) {
    final error = validateName(name, excludeId: id);
    if (error != null) throw WatchlistException(error);
    _update(id, (w) => w.copyWith(name: name.trim()));
  }

  void delete(String id) {
    final remaining = state.watchlists.where((w) => w.id != id).toList();
    if (remaining.length == state.watchlists.length) return;
    final selected = state.selectedId == id
        ? (remaining.isEmpty ? null : remaining.first.id)
        : state.selectedId;
    _commit(WatchlistsState(watchlists: remaining, selectedId: selected));
  }

  void select(String id) {
    if (state.byId(id) == null || state.selectedId == id) return;
    _commit(state.copyWith(selectedId: id));
  }

  AddStockResult addStock(String watchlistId, String symbol) {
    if (!StockCatalog.contains(symbol)) return AddStockResult.unknownSymbol;
    final w = state.byId(watchlistId);
    if (w == null) return AddStockResult.watchlistNotFound;
    if (w.contains(symbol)) return AddStockResult.duplicate;
    _update(watchlistId, (w) => w.copyWith(symbols: [...w.symbols, symbol]));
    return AddStockResult.added;
  }

  void removeStock(String watchlistId, String symbol) {
    _update(watchlistId, (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()));
  }

  /// Moves [symbol] (identified by symbol, never by index) to [toIndex] in
  /// the final list.
  void moveStock(String watchlistId, String symbol, int toIndex) {
    _update(watchlistId, (w) {
      if (!w.contains(symbol)) return w;
      final list = [...w.symbols]..remove(symbol);
      list.insert(toIndex.clamp(0, list.length), symbol);
      return w.copyWith(symbols: list);
    });
  }

  void _update(String id, Watchlist Function(Watchlist) change) {
    final index = state.watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return;
    final updated = [...state.watchlists];
    updated[index] = change(updated[index]);
    _commit(state.copyWith(watchlists: updated));
  }
}

final watchlistsProvider = NotifierProvider<WatchlistsNotifier, WatchlistsState>(WatchlistsNotifier.new);
