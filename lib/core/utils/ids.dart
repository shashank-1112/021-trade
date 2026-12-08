import 'dart:math';

final Random _random = Random.secure();

/// Short, collision-resistant id: time component + random suffix.
/// Avoids pulling in a uuid dependency for a local-only app.
String newId(String prefix) {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rand = List.generate(
    6,
    (_) => _random.nextInt(36).toRadixString(36),
  ).join();
  return '${prefix}_$time$rand';
}
