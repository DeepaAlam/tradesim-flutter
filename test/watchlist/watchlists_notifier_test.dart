import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/features/watchlist/models/watchlist.dart';
import 'package:trading_app/features/watchlist/providers/watchlist_providers.dart';

import '../helpers/test_helpers.dart';

void main() {
  late WatchlistsNotifier notifier;
  late TestHarness h;

  Future<void> setUpWith([Map<String, Object> stored = const {}]) async {
    h = await makeContainer(stored: stored);
    notifier = h.container.read(watchlistsProvider.notifier);
  }

  WatchlistsState stateOf() => h.container.read(watchlistsProvider);

  test('first launch creates a default watchlist', () async {
    await setUpWith();
    final s = stateOf();
    expect(s.watchlists, hasLength(1));
    expect(s.selected!.name, 'My Watchlist');
  });

  test('create, rename and validate names', () async {
    await setUpWith();
    final id = notifier.create('  Banking ');
    expect(stateOf().byId(id)!.name, 'Banking');
    expect(stateOf().selectedId, id, reason: 'new watchlist is selected');

    expect(() => notifier.create(''), throwsA(isA<WatchlistException>()));
    expect(() => notifier.create('banking'), throwsA(isA<WatchlistException>()), reason: 'case-insensitive');

    notifier.rename(id, 'Banks');
    expect(stateOf().byId(id)!.name, 'Banks');
    // Renaming to its own name (any case) is allowed.
    expect(notifier.validateName('BANKS', excludeId: id), isNull);
  });

  test('delete removes the watchlist and fixes the selection', () async {
    await setUpWith();
    final first = stateOf().watchlists.first.id;
    final second = notifier.create('IT');
    notifier.delete(second);
    expect(stateOf().byId(second), isNull);
    expect(stateOf().selected!.id, first);
    notifier.delete(first);
    expect(stateOf().watchlists, isEmpty);
    expect(stateOf().selected, isNull);
  });

  test('add stock, prevent duplicates, allow same stock in other lists', () async {
    await setUpWith();
    final a = notifier.create('A');
    final b = notifier.create('B');
    expect(notifier.addStock(a, 'SBIN'), AddStockResult.added);
    expect(notifier.addStock(a, 'SBIN'), AddStockResult.duplicate);
    expect(notifier.addStock(b, 'SBIN'), AddStockResult.added);
    expect(notifier.addStock(a, 'GOOG'), AddStockResult.unknownSymbol);
    expect(stateOf().byId(a)!.symbols, ['SBIN']);
    expect(stateOf().byId(b)!.symbols, ['SBIN']);
  });

  test('remove stock', () async {
    await setUpWith();
    final id = notifier.create('X');
    notifier.addStock(id, 'ITC');
    notifier.addStock(id, 'LT');
    notifier.removeStock(id, 'ITC');
    expect(stateOf().byId(id)!.symbols, ['LT']);
  });

  test('reorder moves by symbol', () async {
    await setUpWith();
    final id = notifier.create('X');
    for (final s in ['TCS', 'INFY', 'ITC', 'LT']) {
      notifier.addStock(id, s);
    }
    notifier.moveStock(id, 'LT', 0);
    expect(stateOf().byId(id)!.symbols, ['LT', 'TCS', 'INFY', 'ITC']);
    notifier.moveStock(id, 'TCS', 3);
    expect(stateOf().byId(id)!.symbols, ['LT', 'INFY', 'ITC', 'TCS']);
    notifier.moveStock(id, 'INFY', 99); // clamped
    expect(stateOf().byId(id)!.symbols, ['LT', 'ITC', 'TCS', 'INFY']);
  });

  test('watchlists and ordering persist across restarts', () async {
    await setUpWith();
    final id = notifier.create('Persisted');
    for (final s in ['AXISBANK', 'SBIN', 'ITC']) {
      notifier.addStock(id, s);
    }
    notifier.moveStock(id, 'ITC', 0);
    final saved = h.prefs.getString(StorageKeys.watchlists)!;

    // "Restart": brand-new container reading the same stored data.
    await setUpWith({StorageKeys.watchlists: saved});
    final restored = stateOf();
    expect(restored.watchlists, hasLength(2));
    expect(restored.byId(id)!.name, 'Persisted');
    expect(restored.byId(id)!.symbols, ['ITC', 'AXISBANK', 'SBIN']);
    expect(restored.selectedId, id);
  });

  test('deleting every watchlist persists as empty (no defaults re-created)', () async {
    await setUpWith();
    notifier.delete(stateOf().watchlists.first.id);
    final saved = h.prefs.getString(StorageKeys.watchlists)!;
    await setUpWith({StorageKeys.watchlists: saved});
    expect(stateOf().watchlists, isEmpty);
  });

  test('corrupted data falls back to defaults and is backed up', () async {
    await setUpWith({StorageKeys.watchlists: '{not json'});
    expect(stateOf().watchlists, hasLength(1));
    expect(h.prefs.getString('${StorageKeys.watchlists}_corrupt'), '{not json');
  });

  test('unknown and duplicate stored symbols are dropped on load', () async {
    final json = jsonEncode({
      'selectedId': 'w1',
      'watchlists': [
        {
          'id': 'w1',
          'name': 'Old',
          'symbols': ['TCS', 'FAKE', 'TCS', 'ITC'],
        },
      ],
    });
    await setUpWith({StorageKeys.watchlists: json});
    expect(stateOf().byId('w1')!.symbols, ['TCS', 'ITC']);
  });
}
