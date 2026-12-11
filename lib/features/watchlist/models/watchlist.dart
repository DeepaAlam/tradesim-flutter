import 'package:flutter/foundation.dart';

import '../../../core/constants/stock_catalog.dart';

@immutable
class Watchlist {
  Watchlist({required this.id, required this.name, List<String> symbols = const []})
    : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;

  /// Ordered stock symbols. Order = user's drag-and-drop order.
  final List<String> symbols;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist copyWith({String? name, List<String>? symbols}) =>
      Watchlist(id: id, name: name ?? this.name, symbols: symbols ?? this.symbols);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  /// Tolerant parsing: drops unknown or duplicate symbols instead of failing.
  factory Watchlist.fromJson(Map<String, dynamic> json) {
    final rawSymbols = (json['symbols'] as List?) ?? const [];
    final seen = <String>{};
    final symbols = <String>[
      for (final s in rawSymbols)
        if (s is String && StockCatalog.contains(s) && seen.add(s)) s,
    ];
    return Watchlist(id: json['id'] as String, name: json['name'] as String, symbols: symbols);
  }
}

@immutable
class WatchlistsState {
  WatchlistsState({required List<Watchlist> watchlists, this.selectedId})
    : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;
  final String? selectedId;

  /// Currently selected watchlist (falls back to the first one).
  Watchlist? get selected {
    if (watchlists.isEmpty) return null;
    return watchlists.firstWhere((w) => w.id == selectedId, orElse: () => watchlists.first);
  }

  Watchlist? byId(String id) {
    for (final w in watchlists) {
      if (w.id == id) return w;
    }
    return null;
  }

  WatchlistsState copyWith({List<Watchlist>? watchlists, String? selectedId}) =>
      WatchlistsState(watchlists: watchlists ?? this.watchlists, selectedId: selectedId ?? this.selectedId);

  Map<String, dynamic> toJson() => {
    'selectedId': selectedId,
    'watchlists': watchlists.map((w) => w.toJson()).toList(),
  };

  factory WatchlistsState.fromJson(Map<String, dynamic> json) => WatchlistsState(
    selectedId: json['selectedId'] as String?,
    watchlists: [
      for (final w in (json['watchlists'] as List)) Watchlist.fromJson(Map<String, dynamic>.from(w as Map)),
    ],
  );
}
