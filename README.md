# 021 Trade (mock trading app)

A Flutter trading app built around 021 Trade's idea of *"Out of your way. On your side."*:
a calm white-and-gold interface with honest numbers. It has no banners, "trending" lists or nudges.

There is **no backend**. A mock market feed inside the app generates live prices for 10 NSE
stocks, and the app has four features built on it:

| Feature | What it does |
|---|---|
| **Watchlist** | Multiple watchlists (create / rename / delete). Add stocks from a picker that marks the ones already added. Drag to reorder, swipe to remove (with undo). Prices update live in place. |
| **Market** | All 10 stocks with LTP, change and change %. When a price moves, its digits briefly turn green or red and fade back (about 300ms). The fade is skipped when the system asks for reduced motion. |
| **Buy / Sell ticket** | Opens pre-filled from any row. Shows the live LTP and the projected order value, validates inline, and fills at the price at the moment you submit. Leads to a confirmation screen and an order history. |
| **Holdings** | Quantity, average cost, LTP, current value and P&L (₹ and %), all live. Sort by P&L, symbol or value. A summary card shows invested, current value and total P&L. |

Watchlists, wallet balance (starting at ₹10,00,000), holdings and orders are saved and survive restarts.

On launch, the 021 logo draws itself in: the "0" and "2" are traced stroke by stroke, the base bar
wipes in, and the "1" rises as an up-arrow (about 1.9s). The logo is drawn from vectors
(`lib/core/widgets/brand_logo.dart`), not an image. The app opens once both the animation and the
saved data are ready. With reduced motion on, the finished logo shows straight away.

## Run it

```bash
flutter pub get && flutter run
```

You need Flutter on the stable channel (built with 3.38, Dart 3.10). No other setup, keys or
backend. It runs on Android, iOS, macOS and web.

```bash
flutter analyze   # no issues
flutter test      # 79 tests
```

## Architecture

The code is organised by feature, and dependencies point one way:
**models → repositories (storage) → providers / notifiers → UI**.
Business rules live in pure Dart functions that are tested without Flutter. Widgets only display
state and forward taps.

```
lib/
  main.dart, app.dart            ProviderScope, MaterialApp, feed lifecycle
  core/
    constants.dart               tick rates, batch interval, initial balance, limits
    money/money.dart             Decimal math: tick rounding, half-up division, weighted average
    format/formatters.dart       ₹ formatting with Indian grouping (no doubles)
    theme/                       design tokens + ThemeData + TradeColors extension
    widgets/                     loading/empty/error views, flash-on-change, rows, vector logo
  data/
    models/                      immutable Quote, Instrument, Order, Holding, Watchlist, Account
    market/                      instruments, MarketFeed (random walk), QuoteBatcher (throttle)
    storage/                     KeyValueStore (shared_preferences + in-memory for tests)
    repositories/                JSON load/save with safe fallbacks
  features/
    market/                      feed providers, quoteProvider.family, Market screen
    watchlist/                   WatchlistsNotifier, screen, picker, name dialog
    ticket/                      domain/ (validation, execution), form notifier, screens
    account/                     AccountNotifier: wallet + holdings + orders
    holdings/                    domain/ (aggregation, sorting), providers, screen
    splash/                      animated logo launch screen, waits for saved data
    shell/                       app bar + bottom navigation
```

**State management** uses `flutter_riverpod` 3 (`Notifier` / `AsyncNotifier`, no code generation):

- `watchlistsProvider` and `accountProvider` are `AsyncNotifier`s that load from storage, so every
  screen has real loading and error states (with retry). Changes update state synchronously and
  then save in the background, one write at a time.
- The **account** (balance, holdings, orders) is a single immutable value saved under a single
  key. A trade updates all three at once, so a crash can never leave money deducted without the
  shares.
- Holdings rows, their sort order and the summary card all come from **one** provider
  (`holdingsViewProvider`). The summary therefore always equals the sum of the visible rows.

### Rebuild scope

- Each price cell watches `quoteProvider(symbol).select((q) => (q.ltp, q.direction))`. A tick on
  TCS rebuilds only the TCS price cell, and only that cell pulses.
- Rows are keyed with `ValueKey(symbol)` and wrapped in `RepaintBoundary`. Reordering a watchlist,
  or holdings re-sorting as prices move, never puts one stock's price on another stock's row.
- The holdings list watches only the *order* of symbols. A price move rebuilds the list only if it
  changes that order. Otherwise only the affected row and the summary update.
- Hidden tabs and screens under a pushed route are muted by `TickerMode`, which Riverpod 3 uses to
  pause their subscriptions. When they become visible again they show the latest prices at once.

## The market feed

`MarketFeed` (`lib/data/market/market_feed.dart`) is the single source of truth for prices.

- **Price model:** a random walk measured in whole ₹0.05 ticks. Each step has a small random
  move plus a gentle pull back toward the previous close, so prices wander believably instead of
  drifting off. Prices never fall below 20% of the previous close. Randomness is a `double`, but
  it only chooses *how many ticks* to move. The price itself is always an exact `Decimal`.
- **Rate:** a 10ms heartbeat emits however many ticks are due, based on a stopwatch, so the rate
  stays accurate even if timers fire late. After a stall (debugger, slow frame) the backlog is
  dropped rather than replayed.
- **Batching:** the raw tick stream feeds `QuoteBatcher`, which keeps only the latest quote per
  symbol and publishes at most once every **100ms** (`kUiBatchInterval`). At 80 ticks/s the UI
  still updates only about 10 times a second.
- **App-wide lifetime:** the feed is created once and kept alive at the app root, independent of
  any screen. It pauses when the app goes to the background (`paused` / `hidden`) and resumes
  without a burst of catch-up ticks.

### Changing the tick rate

- Edit `kTicksPerSecondPerStock` in `lib/core/constants.dart` (default `1.0`, so 10 ticks/s in
  total).
- Or, at runtime, open **⋮ → Stress-test feed (debug)** in the app bar. This switches to
  `kStressTicksPerSecondPerStock` (8 per stock, 80 ticks/s in total). The Market tab header shows
  the current mode and rate.

## Money precision

- **No `double` for money anywhere.** Prices, balances, order values, average costs and P&L are
  `Decimal` values from the [`decimal`](https://pub.dev/packages/decimal) package.
- Money is **saved as strings** (`"984387.95"`) and parsed back exactly.
- Division is the only step that can produce non-terminating values. It is always rounded
  explicitly (half-up) in `Money.divide`:
  - **Percentages** are rounded to 2 decimal places.
  - **Weighted average cost** is kept to 4 decimal places, so repeated averaging doesn't drift.
    It is shown to 2.
- **Order value and P&L** are exact products and differences (`qty × price`), so totals add up
  exactly.
- **Display:** values are rounded to 2 decimal places as `Decimal`. Only the whole-rupee part goes
  through `intl`'s Indian grouping pattern (`₹12,34,567.89`), so no float rounding ever reaches the
  screen.

## Order rules

- **Quantity:** must be a whole number between 1 and 1,00,00,000. Empty, zero, negative,
  fractional, non-numeric and oversized inputs each get their own inline message.
- **Buy:** the order value at the live LTP must not exceed available funds. Buying re-averages the
  cost of an existing holding.
- **Sell:** you can sell at most the quantity you hold. Selling credits the balance, keeps the
  average cost, and removes the holding when it reaches zero.
- **Fill price:** on submit, the order fills at the feed's latest price *at that moment*, not the
  (up to 100ms older) price on screen. Validation runs again against that price. The confirmation
  screen shows the actual fill price.
- **Double-submit:** blocked by a flag that is checked and set synchronously in the form notifier,
  and the button is disabled while the order is placed.

## Resilience

- Missing saved data starts fresh: a default watchlist and ₹10,00,000.
- If saved data is corrupt, the app falls back to safe defaults. Individual bad entries (unknown
  symbols, malformed holdings or orders, duplicate ids) are dropped and everything valid is kept.
- If reading storage fails, the screen shows an error state with a retry button.

## Tests

| File | Covers |
|---|---|
| `test/core/money_test.dart` | Exact arithmetic, half-up division, tick rounding, weighted average cost, INR formatting |
| `test/features/order_test.dart` | Quantity parsing, buy/sell validation, trade execution, history cap |
| `test/features/holdings_aggregation_test.dart` | Row valuation, summary = sum of rows, sorting, loss→gain re-sort |
| `test/data/watchlist_test.dart` | Reorder index convention, add/remove, notifier + persistence, name rules |
| `test/data/storage_test.dart` | Round-trips, corrupt/missing data fallbacks |
| `test/data/market_feed_test.dart` | Tick grid, price floor, batching, pause/resume |
| `test/features/ticket_screen_test.dart` | Widget test: inline validation errors, successful buy, rapid double tap |
| `test/app_smoke_test.dart` | App boots and shows live data |
| `test/features/splash_test.dart` | Logo draws in then hands off to the app, reduced motion skips it, timeline completes |
| `test/ui/large_text_test.dart` | Every screen lays out without overflow on a 360dp phone at 100% and 200% text |

## App icons

The icons for Android (adaptive and legacy), iOS, macOS and web are generated from
`assets/branding/logo_master.png`:

```bash
python3 tool/generate_brand_assets.py   # needs Pillow
```

The native launch screens show only the brand off-white (`#FAF7F0`), so the system splash hands
straight off to the animated logo with no jump.

## Known limitations

- **Mock market:** every order is a market order that fills instantly and in full. There are no
  limit orders, order book, brokerage, taxes or settlement (T+1), and no market hours.
- **No day rollover:** "previous close" is the fixed starting price. Day change is measured from
  it for the whole session, and prices restart from it on each launch. Holdings and balances do
  persist.
- **Order history** keeps the latest 500 orders.
- **Background behaviour:** the feed pauses while the app is backgrounded, so prices don't move
  while you're away. They continue from where they were.
- **Light theme only, English only.** Basic accessibility labels are in place, but there has been
  no full screen-reader audit.
- **Saving:** if writing to storage fails while a watchlist is edited, the change stays in memory
  and the failure is only logged. A failed save while placing an order rolls the order back and
  shows an error.
