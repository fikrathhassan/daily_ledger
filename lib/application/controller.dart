import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/ledger.dart';

final repository = Provider<Repository>((_) => throw UnimplementedError());
final ledger = AsyncNotifierProvider<Ledger, List<Book>>(Ledger.new);

class Ledger extends AsyncNotifier<List<Book>> {
  bool _busy = false;

  @override
  Future<List<Book>> build() => ref.watch(repository).load();

  Future<void> _commit(List<Book> next) async {
    if (_busy) throw StateError('busy');
    _busy = true;
    try {
      await ref.read(repository).save(next);
      state = AsyncData(List.unmodifiable(next));
    } finally {
      _busy = false;
    }
  }

  Future<void> book(int? id, String? name) async {
    final books = state.requireValue;
    if (name != null &&
        (name.trim().isEmpty ||
            books.any(
              (b) =>
                  b.id != id &&
                  b.name.toLowerCase() == name.trim().toLowerCase(),
            ))) {
      throw const FormatException();
    }
    await _commit([
      if (id == null && name != null)
        Book(DateTime.now().microsecondsSinceEpoch, name.trim(), []),
      for (final b in books)
        if (b.id != id)
          b
        else if (name != null)
          Book(b.id, name.trim(), b.entries),
    ]);
  }

  Future<void> entry(int bookId, int id, Entry? item) => _commit([
    for (final b in state.requireValue) b.id == bookId ? b.change(id, item) : b,
  ]);
}
