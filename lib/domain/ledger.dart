int? parseAmount(String text) {
  final s = text.trim();
  if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final amount =
      int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
  return amount == 0 ? null : amount;
}

class Entry {
  final int id, value;
  final String note, category, mode;
  final DateTime date;
  const Entry(
    this.id,
    this.value,
    this.date,
    this.note,
    this.category,
    this.mode,
  );
}

class Book {
  final int id;
  final String name;
  final List<Entry> entries;
  Book(this.id, this.name, Iterable<Entry> items)
    : entries = List.unmodifiable(
        items.toList()..sort((a, b) {
          final c = b.date.compareTo(a.date);
          return c == 0 ? b.id.compareTo(a.id) : c;
        }),
      );
  Book change(int key, Entry? item) => Book(id, name, [
    for (final e in entries)
      if (e.id != key) e,
    ?item,
  ]);
}

class Totals {
  final BigInt income, expense;
  BigInt get net => income - expense;
  Totals._(this.income, this.expense);
  factory Totals(Iterable<Entry> items) {
    var plus = BigInt.zero, minus = BigInt.zero;
    for (final e in items) {
      if (e.value > 0) {
        plus += BigInt.from(e.value);
      } else {
        minus -= BigInt.from(e.value);
      }
    }
    return Totals._(plus, minus);
  }
}

abstract interface class Repository {
  Future<List<Book>> load();
  Future<void> saveBook(int id, String? name);
  Future<void> saveEntry(int bookId, int id, Entry? item);
}
