/// App-wide tunables. Change values here rather than in widgets or services.
library;

/// Normal feed speed: price ticks per second, per stock (10 stocks).
const double kTicksPerSecondPerStock = 1.0;

/// Stress-test feed speed (debug toggle): 8 ticks/s/stock = 80 ticks/s total.
const double kStressTicksPerSecondPerStock = 8.0;

/// UI updates are batched: ticks are collected and published at most once
/// per this interval, so widgets rebuild ~10 times a second at most.
const Duration kUiBatchInterval = Duration(milliseconds: 100);

/// NSE equity tick size, in rupees.
const String kTickSize = '0.05';

/// Starting wallet balance in rupees (₹10,00,000).
const String kInitialBalance = '1000000';

/// Upper bound on one order's quantity. Keeps inputs sane and every
/// quantity well inside the integer range on all platforms (including web).
const int kMaxOrderQuantity = 10000000;

/// Most recent orders kept in history (oldest are trimmed).
const int kMaxStoredOrders = 500;

/// Longest allowed watchlist name.
const int kMaxWatchlistNameLength = 24;
