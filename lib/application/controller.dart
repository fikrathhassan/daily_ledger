import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/ledger.dart';

final repository = Provider<Repository>((_) => throw UnimplementedError());
final ledger = AsyncNotifierProvider<Ledger, List<Book>>(Ledger.new);

class Ledger extends AsyncNotifier<List<Book>> {
  bool _busy = false;
  @override
  Future<List<Book>> build() => ref.watch(repository).load();
  Future<void> _commit(
    List<Book> next,
    Future<void> Function(Repository) persist,
  ) async {
    if (_busy) throw StateError('busy');
    _busy = true;
    try {
      await persist(ref.read(repository));
      state = AsyncData(List.unmodifiable(next));
    } finally {
      _busy = false;
    }
  }

  Future<void> book(int? id, String? name) async {
    final books = state.requireValue;
    final trimmed = name?.trim();
    if (trimmed != null &&
        (trimmed.isEmpty ||
            books.any(
              (b) =>
                  b.id != id && b.name.toLowerCase() == trimmed.toLowerCase(),
            ))) {
      throw const FormatException();
    }
    final key = id ?? DateTime.now().microsecondsSinceEpoch;
    await _commit([
      if (id == null && trimmed != null) Book(key, trimmed, []),
      for (final b in books)
        if (b.id != id)
          b
        else if (trimmed != null)
          Book(b.id, trimmed, b.entries),
    ], (db) => db.saveBook(key, trimmed));
  }

  Future<void> entry(int bookId, int id, Entry? item) => _commit([
    for (final b in state.requireValue) b.id == bookId ? b.change(id, item) : b,
  ], (db) => db.saveEntry(bookId, id, item));
}
