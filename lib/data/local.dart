import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/ledger.dart';
import 'database.dart';

class Local implements Repository {
  Local({Directory? directory}) : _directory = directory;
  final Directory? _directory;
  Future<Directory> get _root async =>
      _directory ?? await getApplicationSupportDirectory();
  late final _db = LedgerDb(
    LazyDatabase(
      () async => NativeDatabase.createInBackground(
        File('${(await _root).path}/ledger.sqlite'),
      ),
    ),
  );
  Future<void> close() => _db.close();

  // Commit the marker with the imported rows. A failed import can be retried.
  Future<void> _import() async {
    const source = 'ledger-v1.json';
    if (await (_db.select(
          _db.imports,
        )..where((i) => i.source.equals(source))).getSingleOrNull() !=
        null) {
      return;
    }
    final file = File('${(await _root).path}/$source');
    if (await file.exists()) {
      final List records = jsonDecode(await file.readAsString());
      await _db.batch((batch) {
        int position = records.length;
        for (final b in records) {
          batch.insert(
            _db.books,
            BookRow(id: b['id'], name: b['name'], position: position--),
          );
          for (final e in b['entries']) {
            batch.insert(
              _db.entries,
              EntryRow(
                bookId: b['id'],
                id: e['id'],
                amount: e['value'],
                occurred: DateTime.parse(e['date']).toIso8601String(),
                note: e['note'],
                category: e['category'],
                mode: e['mode'],
              ),
            );
          }
        }
      });
    }
    await _db.into(_db.imports).insert(ImportsCompanion.insert(source: source));
  }

  @override
  Future<List<Book>> load() => _db.transaction(() async {
    await _import();
    final books = await (_db.select(
      _db.books,
    )..orderBy([(b) => OrderingTerm.desc(b.position)])).get();
    final grouped = <int, List<Entry>>{};
    for (final e in await _db.select(_db.entries).get()) {
      (grouped[e.bookId] ??= []).add(
        Entry(
          e.id,
          e.amount,
          DateTime.parse(e.occurred),
          e.note,
          e.category,
          e.mode,
        ),
      );
    }
    return [for (final b in books) Book(b.id, b.name, grouped[b.id] ?? [])];
  });
  @override
  Future<void> saveBook(int id, String? name) => _db.transaction(() async {
    if (name == null) {
      await (_db.delete(_db.books)..where((b) => b.id.equals(id))).go();
      return;
    }
    final changed = await (_db.update(
      _db.books,
    )..where((b) => b.id.equals(id))).write(BooksCompanion(name: Value(name)));
    if (changed == 0) {
      final max = _db.books.position.max();
      final last = await (_db.selectOnly(
        _db.books,
      )..addColumns([max])).getSingle();
      await _db
          .into(_db.books)
          .insert(
            BookRow(id: id, name: name, position: (last.read(max) ?? 0) + 1),
          );
    }
  });
  @override
  Future<void> saveEntry(int bookId, int id, Entry? item) async {
    if (item == null) {
      await (_db.delete(
        _db.entries,
      )..where((e) => e.bookId.equals(bookId) & e.id.equals(id))).go();
      return;
    }
    await _db
        .into(_db.entries)
        .insertOnConflictUpdate(
          EntryRow(
            bookId: bookId,
            id: id,
            amount: item.value,
            occurred: item.date.toIso8601String(),
            note: item.note,
            category: item.category,
            mode: item.mode,
          ),
        );
  }
}
