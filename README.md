# TradeSim – Simulated Stock Trading App (Flutter)

A simulated NSE stock-trading app built with Flutter. It streams live mock prices for 10 stocks, and lets you manage multiple watchlists, place Buy/Sell market orders against a virtual ₹10,00,000 wallet, and track holdings with live P&L.

**No backend, no APIs, no keys.** All business logic runs locally in Dart, and data is persisted with `SharedPreferences`.

```bash
flutter pub get
flutter run
```

---

## Features

| Feature | Highlights |
|---|---|
| **Market** | All 10 stocks streaming live · green/red price flash · Normal / **Stress (10 ticks/s per stock = 100 updates/s)** toggle · measured updates/sec meter · advancers/decliners bar |
| **Watchlist** | Multiple watchlists · create / rename / delete (with confirmation) · stock picker (duplicates blocked, same stock allowed in other lists) · drag-and-drop reorder · swipe or ✕ to remove with **Undo** · empty states · fully persisted incl. order |
| **Buy/Sell ticket** | Buy/Sell toggle · stock dropdown (prefilled from any row) · live LTP · live order value · wallet & owned shares · inline validation · review sheet with live price · **executes at the LTP at the moment of confirmation** · confirmation screen |
| **Holdings** | Qty, avg cost, LTP, current value, P&L ₹ and % per row · summary (invested, current, total P&L, P&L %) · sort by P&L ↓ (default), P&L ↑, Symbol, Current value · live re-sorting · tap a holding to sell it |
| **Orders** | Wallet balance · order history (newest first) · tap for order details · "Reset portfolio" for demos |

Stocks: `RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK`.

## Tech stack

| Concern | Choice |
|---|---|
| UI | Flutter (stable 3.44), Material 3, custom dark trading theme |
| State management | `flutter_riverpod` 3 |
| Navigation | `go_router` 17 (`StatefulShellRoute.indexedStack` for the bottom nav) |
| Persistence | `shared_preferences` + JSON |
| Market feed | Dart `Timer` + `StreamController.broadcast` |
| Money maths | `decimal` (no `double` anywhere in prices, balances or P&L) |
| Formatting | `intl` (dates); ₹ amounts use a small custom formatter with Indian digit grouping (₹12,34,567.89) |
| Tests | `flutter_test` (unit + widget) |

## Architecture

```
lib/
  main.dart                 # loads SharedPreferences, then runApp
  app.dart                  # MaterialApp.router, theme, starts the feed
  core/
    constants/              # stock catalog, app constants, storage keys
    theme/                  # colours + ThemeData
    utils/                  # Decimal division/percent, ₹ formatting, ids
    widgets/                # EmptyState, ConfirmDialog, ChangeText, KeyValueRow…
  providers/app_providers.dart   # sharedPreferencesProvider, clockProvider
  routing/                  # routes, GoRouter config, bottom-nav shell
  features/
    market/                 # StockQuote, MarketMode, MarketDataService, providers, screen, QuoteRow, PriceFlash
    watchlist/              # Watchlist model, repository, notifier, screen, picker, name dialog
    portfolio/              # PortfolioState (wallet+holdings+orders), repository, notifier
    orders/                 # TradeOrder, QuantityParser, OrderExecutor, ticket evaluator, ticket/confirm/history screens
    holdings/               # Holding, HoldingView/Summary, HoldingsCalculator, providers, screen
test/                       # mirrors lib/ + widget flow tests
```

**Layers inside each feature**

- **models**: immutable data classes with `toJson`/`fromJson`.
- **services**: pure Dart business logic with no Flutter and no Riverpod (`OrderExecutor`, `QuantityParser`, `HoldingsCalculator`, `MarketDataService`). This is where most unit tests point.
- **repositories**: the only code that touches `SharedPreferences`.
- **providers**: Riverpod `Notifier`s and derived providers that connect services, repositories and UI.
- **screens / widgets**: rendering and local form state only.

### Key design decisions

1. **One market feed.** `MarketDataService` owns the only `Timer` and the only `StreamController`. Its provider is not auto-disposed, so the feed starts once (from `TradingApp`) and keeps running across navigation. Watchlist, Holdings, Ticket and Market all read from it; none creates its own feed.
2. **One batched update per tick.** In stress mode, a timer tick updates all 10 stocks but emits **one** `MarketUpdate`. That gives 10 state updates/s instead of 100.
3. **Per-symbol selectors.** `marketQuotesProvider` holds the snapshot through **one** stream subscription. `quoteProvider(symbol)` uses `select`. Stocks that didn't move keep the *same* `StockQuote` instance, so only rows whose stock ticked rebuild. Screens (Market, Watchlist) don't rebuild on ticks at all.
4. **Stable identity.** Every row is keyed by its stock symbol (`ValueKey(symbol)`), and reorder/remove operations take a *symbol*, never an index. After a drag, Flutter moves the existing element, so a row can never show another stock's price. Removing a row disposes its auto-dispose `quoteProvider` subscription.
5. **Atomic orders.** Wallet, holdings and orders live in one immutable `PortfolioState`. `OrderExecutor.execute` is a pure function `(state, order, price) → new state | failure`. The notifier swaps the state once and writes it once to a single storage key, so a partial update (cash debited without a holding, say) cannot happen.
6. **Latest LTP at submission.** `PortfolioNotifier.placeOrder` reads the price from `MarketDataService` *inside* the synchronous call that applies the order. The ticket screen never passes a price. Dart is single-threaded, so no tick can land between reading the price and applying the new state. If the price moved enough to make the order invalid (e.g. insufficient funds), it is rejected cleanly.
7. **Safe restoration.** `main()` awaits `SharedPreferences.getInstance()` *before* `runApp` and injects it with `overrideWithValue`. Notifiers therefore load saved data synchronously in `build()`, and default values can never be shown or saved over real data. Missing data means first-launch defaults. Corrupted JSON falls back to defaults, and the raw data is backed up under `<key>_corrupt` instead of being lost.
8. **Off-screen tabs pause.** Hidden bottom-nav tabs are wrapped in `TickerMode(false)` by go_router, and Riverpod 3 pauses widget subscriptions there. Hidden screens do no work, and when you return they show the latest price immediately.

## How the mock market feed works

- Each stock starts at a realistic price. Prices always sit on the NSE tick grid (multiples of ₹0.05).
- On every timer tick, each stock moves with probability `updateProbability`. The move is a Gaussian random walk (`volatility` = standard deviation of % move per tick) with slight mean-reversion toward the opening price, so long stress runs stay realistic. Randomness only picks the *number of ₹0.05 steps*; the price itself is computed with `Decimal`.
- `change = LTP − initial price`, `change% = change / initial × 100`. `previousPrice` drives the green/red flash.

| Mode | Timer | Per stock | Overall |
|---|---|---|---|
| Normal | 1000 ms | ~0.6 ticks/s | ~6 updates/s |
| Stress | 100 ms | 10 ticks/s | 100 updates/s |

The mode can be switched on the Market screen, where a meter shows the measured updates/sec. Modes live in `MarketMode`, so the frequency is easy to configure.

## Calculations

```
Order value        = Quantity × current LTP
New average cost   = (Qe × Ae + Qn × P) / (Qe + Qn)     (rounded half-up to 4 dp)
Invested value     = Quantity × Average cost
Current value      = Quantity × LTP
P&L                = Current value − Invested value
P&L %              = P&L / Invested value × 100
```

Selling does not change the average cost of the remaining shares, and a holding sold down to zero is removed. The holdings summary is summed from the very rows on screen, computed from one price snapshot, so it always matches the rows.

## Running

Requirements: Flutter stable (tested on 3.44.0 / Dart 3.12). No other setup is needed.

```bash
flutter pub get
flutter run                 # pick any device: Android, iOS, macOS, Chrome…
```

## Tests

```bash
flutter test                # 66 unit + widget tests
flutter analyze             # static analysis (0 issues)
```

| Area | File |
|---|---|
| Market feed (ticks, change maths, batching, multiple subscribers, ≥ 50 updates/s, 10k-tick consistency, per-symbol selector) | `test/market/market_data_service_test.dart` |
| Watchlists (CRUD, duplicates, reorder by symbol, persistence, corruption) | `test/watchlist/watchlists_notifier_test.dart` |
| Quantity validation | `test/orders/quantity_parser_test.dart` |
| Order execution (buy/sell, avg cost, insufficient funds/holdings, exact Decimal maths) | `test/orders/order_executor_test.dart` |
| Latest-LTP execution, no partial updates, persistence | `test/orders/portfolio_notifier_test.dart` |
| Holdings P&L, summary, sorting, live re-sort, zero-qty removal, persistence | `test/holdings/holdings_test.dart` |
| ₹ formatting, Decimal division | `test/core/formatters_test.dart` |
| Widget flows: market ticks, watchlist, buy at latest LTP, validation, holdings sort, restoration | `test/widget/app_flows_test.dart` |

## Assumptions

- **Change baseline:** absolute and % change are measured against each stock's initial (session reference) price, the way brokers show day change.
- **Market orders only:** fills are instant at LTP, with no brokerage, taxes, lots or market hours.
- **Starting wallet:** ₹10,00,000. "Reset portfolio" (Orders → ⋮) restores it, and watchlists are kept.
- **Quantity:** whole shares only, from 1 to 1,00,000 per order. The field accepts any text so the user gets a clear inline error (e.g. for `2.5`) instead of silently ignored keystrokes.
- **Tap targets:** tapping a Market or Watchlist row opens the ticket on **Buy**; tapping a Holding opens it on **Sell**. The side can be switched either way.
- **First launch:** one starter watchlist ("My Watchlist") is created. If you delete every watchlist, that choice persists and the starter list is not re-created.
- **Average cost precision:** stored to 4 decimal places (half-up) and displayed to 2.
- **Prices aren't persisted:** the mock feed restarts from the reference prices on each launch, as the brief allows.

## Walkthrough video script (~6–7 min)

1. **Intro (30 s).** Show the README section "Running". Run `flutter pub get && flutter run` and explain that there is no backend, all logic is local, and storage is SharedPreferences.
2. **Market (1 min).**
   - Point out the 10 stocks ticking and the green/red flash.
   - Advancers/decliners bar.
   - Switch to **Stress**: the meter shows ~100 updates/s. Scroll the list to show it stays smooth.
   - Explain the single `MarketDataService`, the batched updates, and that `quoteProvider(symbol)` means only ticking rows rebuild.
3. **Watchlist (1.5 min).**
   - Show the default list. Add ITC via the picker; TCS is already greyed out, so duplicates are blocked.
   - Create a "Banking" watchlist and add HDFCBANK, which is also in "My Watchlist". Switch between lists: both show the same live price.
   - Drag to reorder, then swipe to remove and tap **Undo**.
   - Rename the list, then delete one (confirmation dialog).
   - Explain symbol keys and why indexes are never used.
4. **Buy (1.5 min).**
   - Tap RELIANCE: the ticket opens prefilled.
   - Type `2.5`, `0`, `-1` and empty to show the inline errors. Type `1000` to show *Insufficient balance* and the disabled button.
   - Enter `10` and watch the order value tick. Review: the sheet price keeps moving. Confirm, and the confirmation screen shows the **executed** price.
   - Explain that the price is read at submission inside `placeOrder`.
   - Buy RELIANCE again at a different price, then open Holdings and verify the new average cost aloud.
5. **Sell (45 s).**
   - Tap the RELIANCE holding: the ticket opens on Sell. Try selling more than owned (error), then sell part.
   - Sell the rest and show the holding disappear and the wallet credited in Orders.
6. **Holdings (1 min).**
   - Buy 2–3 more stocks and show the live P&L and the summary matching the rows.
   - Change the sort (P&L ↓/↑, Symbol, Value). With Stress mode on, rows re-sort as P&L changes.
7. **Persistence (30 s).** Fully quit and relaunch the app: watchlists (with order), wallet, holdings and order history are all restored.
8. **Quality (30 s).** Run `flutter analyze` and `flutter test` (all green), and skim the folder structure.
