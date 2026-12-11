/// Generates unique, sortable ids without extra dependencies.
class IdGenerator {
  IdGenerator._();

  static int _counter = 0;

  static String next(String prefix) {
    _counter = (_counter + 1) % 1000;
    final ts = DateTime.now().microsecondsSinceEpoch;
    return '$prefix-$ts-${_counter.toString().padLeft(3, '0')}';
  }
}
