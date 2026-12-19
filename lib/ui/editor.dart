import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/controller.dart';
import '../domain/ledger.dart';
import 'resources.dart';

Future<void> edit(
  BuildContext context, {
  Book? book,
  Entry? entry,
  bool? income,
}) => showDialog<void>(
  context: context,
  builder: (_) => Editor(book, entry, income),
);
Future<bool> confirm(BuildContext context, bool book) async {
  final r = context.r;
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(book ? r.deleteBook : r.deleteEntry),
          content: Text(r.warning),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(r.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: r.red),
              onPressed: () => Navigator.pop(c, true),
              child: Text(r.remove),
            ),
          ],
        ),
      ) ??
      false;
}

class Editor extends ConsumerStatefulWidget {
  final Book? book;
  final Entry? entry;
  final bool? income;
  const Editor(this.book, this.entry, this.income, {super.key});
  @override
  ConsumerState<Editor> createState() => _Editor();
}

class _Editor extends ConsumerState<Editor> {
  late final e = widget.entry, b = widget.book;
  late final transaction = e != null || widget.income != null;
  late bool income = widget.income ?? ((e?.value ?? 0) > 0);
  late DateTime date = e?.date ?? DateTime.now();
  late String name = b?.name ?? '',
      note = e?.note ?? '',
      category = e?.category ?? '';
  String amount = '';
  String? mode, error;
  bool busy = false;
  Future<void> commit({bool deleting = false}) async {
    final r = context.r;
    final store = ref.read(ledger.notifier);
    if (deleting && (!await confirm(context, false) || !mounted)) return;
    final value = parseAmount(amount);
    if (transaction && !deleting && value == null) {
      setState(() => error = r.invalidAmount);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (transaction) {
        final id = e?.id ?? DateTime.now().microsecondsSinceEpoch;
        await store.entry(
          b!.id,
          id,
          deleting
              ? null
              : Entry(
                  id,
                  income ? value! : -value!,
                  date,
                  note.trim(),
                  category.trim(),
                  mode ?? e?.mode ?? r.modes.first,
                ),
        );
      } else {
        await store.book(b?.id, name);
      }
      if (mounted) Navigator.pop(context);
    } catch (ex) {
      if (mounted) {
        setState(() {
          busy = false;
          error = ex is FormatException ? r.invalidName : r.failure;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final gap = SizedBox(height: r.space);
    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: r.bg,
        insetPadding: EdgeInsets.all(r.space),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(r.pad),
          child: SizedBox(
            width: r.panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  transaction
                      ? (e == null ? (income ? r.income : r.expense) : r.edit)
                      : (b == null ? r.create : r.rename),
                  style: context.fonts.titleLarge,
                ),
                gap,
                if (!transaction)
                  TextFormField(
                    initialValue: name,
                    autofocus: true,
                    onChanged: (v) => name = v,
                    onFieldSubmitted: (_) {
                      if (!busy) commit();
                    },
                    decoration: InputDecoration(labelText: r.name),
                  )
                else ...[
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: true, label: Text(r.income)),
                      ButtonSegment(value: false, label: Text(r.expense)),
                    ],
                    selected: {income},
                    onSelectionChanged: (v) => setState(() => income = v.first),
                  ),
                  gap,
                  TextFormField(
                    autofocus: true,
                    initialValue: e == null
                        ? ''
                        : r.decimal(BigInt.from(e!.value)),
                    onChanged: (v) => amount = v,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: r.amount),
                  ),
                  gap,
                  TextFormField(
                    initialValue: note,
                    onChanged: (v) => note = v,
                    decoration: InputDecoration(labelText: r.note),
                  ),
                  gap,
                  TextFormField(
                    initialValue: category,
                    onChanged: (v) => category = v,
                    decoration: InputDecoration(labelText: r.category),
                  ),
                  gap,
                  DropdownButtonFormField<String>(
                    initialValue: e?.mode ?? r.modes.first,
                    items: [
                      for (final m in r.modes)
                        DropdownMenuItem(value: m, child: Text(m)),
                    ],
                    onChanged: (v) => mode = v,
                    decoration: InputDecoration(labelText: r.mode),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2200),
                      );
                      if (d != null && mounted) {
                        setState(
                          () => date = DateTime(
                            d.year,
                            d.month,
                            d.day,
                            date.hour,
                            date.minute,
                            date.second,
                            date.millisecond,
                            date.microsecond,
                          ),
                        );
                      }
                    },
                    label: Text(r.date(date)),
                  ),
                ],
                if (error != null) Text(error!, style: TextStyle(color: r.red)),
                gap,
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: r.small,
                  children: [
                    if (e != null)
                      IconButton(
                        tooltip: r.remove,
                        onPressed: busy ? null : () => commit(deleting: true),
                        icon: Icon(Icons.delete_outline, color: r.red),
                      ),
                    TextButton(
                      onPressed: busy ? null : () => Navigator.pop(context),
                      child: Text(r.cancel),
                    ),
                    FilledButton(
                      onPressed: busy ? null : () => commit(),
                      child: Text(r.save),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized && e != null) {
      amount = context.r.decimal(BigInt.from(e!.value));
      _initialized = true;
    }
  }

  bool _initialized = false;
}
