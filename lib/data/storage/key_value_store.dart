import 'package:shared_preferences/shared_preferences.dart';

/// Minimal string key-value storage, so repositories can be tested with an
/// in-memory store instead of platform channels.
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

/// Production store backed by `shared_preferences`.
class SharedPrefsStore implements KeyValueStore {
  SharedPrefsStore([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// In-memory store for tests.
class MemoryStore implements KeyValueStore {
  MemoryStore([Map<String, String>? initial]) : data = {...?initial};

  final Map<String, String> data;

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);
}

/// Runs writes one after another so a slow earlier save can never land
/// after (and overwrite) a newer one.
class SerialWriter {
  Future<void> _last = Future.value();

  Future<void> run(Future<void> Function() write) {
    final next = _last.catchError((Object _) {}).then((_) => write());
    _last = next;
    return next;
  }
}
