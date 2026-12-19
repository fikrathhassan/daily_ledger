import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/ledger.dart';

class Local implements Repository {
  Future<File> get file async =>
      File('${(await getApplicationSupportDirectory()).path}/ledger-v1.json');
  @override
  Future<List<Book>> load() async {
    final f = await file;
    if (!await f.exists()) return [];
    final List rows = jsonDecode(await f.readAsString());
    return [
      for (final b in rows)
        Book(b['id'], b['name'], [
          for (final e in b['entries'])
            Entry(
              e['id'],
              e['value'],
              DateTime.parse(e['date']),
              e['note'],
              e['category'],
              e['mode'],
            ),
        ]),
    ];
  }

  @override
  Future<void> save(List<Book> books) async {
    final f = await file;
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(
      jsonEncode([
        for (final b in books)
          {
            'id': b.id,
            'name': b.name,
            'entries': [
              for (final e in b.entries)
                {
                  'id': e.id,
                  'value': e.value,
                  'date': e.date.toIso8601String(),
                  'note': e.note,
                  'category': e.category,
                  'mode': e.mode,
                },
            ],
          },
      ]),
      flush: true,
    );
    await tmp.rename(f.path);
  }
}
