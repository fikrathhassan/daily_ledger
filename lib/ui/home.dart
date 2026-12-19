import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/controller.dart';
import '../domain/ledger.dart';
import 'editor.dart';
import 'resources.dart';

const bookRoute = 'book/:id';

class Home extends ConsumerStatefulWidget {
  final int? id;
  const Home({super.key, this.id});
  @override
  ConsumerState<Home> createState() => _Home();
}

class _Home extends ConsumerState<Home> {
  String query = '';
  bool? filter;
  DateTimeRange? range;
  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return ref
        .watch(ledger)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, _) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(r.failure),
                  FilledButton(
                    onPressed: () => ref.invalidate(ledger),
                    child: Text(r.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (books) {
            final book = books.where((b) => b.id == widget.id).firstOrNull;
            final items =
                book?.entries ?? books.expand((b) => b.entries).toList();
            final totals = Totals(items);
            var net = totals.net;
            final running = <int, BigInt>{};
            for (final e in items) {
              running[e.id] = net;
              net -= BigInt.from(e.value);
            }
            final visible = book == null
                ? books
                      .where((b) => b.name.toLowerCase().contains(query))
                      .toList()
                : <Book>[];
            final rows = book == null
                ? <Entry>[]
                : items.where((e) {
                    final day = DateUtils.dateOnly(e.date);
                    return (filter == null || filter == (e.value > 0)) &&
                        (range == null ||
                            (!day.isBefore(range!.start) &&
                                !day.isAfter(range!.end))) &&
                        '${e.note} ${e.category} ${e.mode} ${r.decimal(BigInt.from(e.value))}'
                            .toLowerCase()
                            .contains(query);
                  }).toList();
            final size = book == null ? visible.length : rows.length;
            return Scaffold(
              appBar: AppBar(
                leading: book == null
                    ? Icon(Icons.auto_stories_rounded, color: r.blue)
                    : null,
                title: Text(book?.name ?? r.title),
                actions: [
                  if (book != null)
                    PopupMenuButton<bool>(
                      tooltip: r.actions,
                      itemBuilder: (_) => [
                        PopupMenuItem(value: true, child: Text(r.rename)),
                        PopupMenuItem(
                          value: false,
                          child: Text(r.remove, style: TextStyle(color: r.red)),
                        ),
                      ],
                      onSelected: (rename) async {
                        if (rename) {
                          await edit(context, book: book);
                          return;
                        }
                        if (await confirm(context, true) && context.mounted) {
                          try {
                            await ref.read(ledger.notifier).book(book.id, null);
                            if (context.mounted) context.pop();
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(r.failure)),
                              );
                            }
                          }
                        }
                      },
                    )
                  else
                    Padding(
                      padding: EdgeInsets.only(right: r.pad),
                      child: Text(r.local, style: context.fonts.labelMedium),
                    ),
                ],
              ),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: r.maxWidth),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            padding: EdgeInsets.all(r.pad),
                            itemCount: size + 1,
                            itemBuilder: (context, i) {
                              if (i == 0) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Summary(totals, book == null),
                                    SizedBox(height: r.pad),
                                    Text(
                                      book == null ? r.books : r.entries,
                                      style: context.fonts.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: r.space),
                                    if (book == null
                                        ? books.isNotEmpty
                                        : items.isNotEmpty) ...[
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              onChanged: (s) => setState(
                                                () => query = s
                                                    .trim()
                                                    .toLowerCase(),
                                              ),
                                              decoration: InputDecoration(
                                                prefixIcon: const Icon(
                                                  Icons.search,
                                                ),
                                                hintText: book == null
                                                    ? r.searchBooks
                                                    : r.search,
                                              ),
                                            ),
                                          ),
                                          if (book != null)
                                            IconButton(
                                              tooltip: range == null
                                                  ? r.range
                                                  : r.clear,
                                              icon: Icon(
                                                range == null
                                                    ? Icons.date_range
                                                    : Icons.event_busy,
                                              ),
                                              onPressed: () async {
                                                if (range != null) {
                                                  setState(() => range = null);
                                                  return;
                                                }
                                                final picked =
                                                    await showDateRangePicker(
                                                      context: context,
                                                      firstDate: DateTime(1900),
                                                      lastDate: DateTime(2200),
                                                    );
                                                if (mounted) {
                                                  setState(
                                                    () => range = picked,
                                                  );
                                                }
                                              },
                                            ),
                                        ],
                                      ),
                                      if (range != null)
                                        Text(
                                          '${r.date(range!.start)} – ${r.date(range!.end)}',
                                        ),
                                      if (book != null)
                                        Wrap(
                                          spacing: r.small,
                                          children: [
                                            for (final type in <bool?>[
                                              null,
                                              true,
                                              false,
                                            ])
                                              ChoiceChip(
                                                showCheckmark: false,
                                                label: Text(
                                                  type == null
                                                      ? r.all
                                                      : type
                                                      ? r.income
                                                      : r.expense,
                                                ),
                                                selected: filter == type,
                                                onSelected: (_) => setState(
                                                  () => filter = type,
                                                ),
                                              ),
                                          ],
                                        ),
                                      SizedBox(height: r.space),
                                    ],
                                    if (size == 0)
                                      Container(
                                        padding: EdgeInsets.all(r.pad),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            r.radius,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            CircleAvatar(
                                              radius: r.hero,
                                              backgroundColor: r.light,
                                              child: Icon(
                                                book == null
                                                    ? Icons.library_add_outlined
                                                    : Icons
                                                          .receipt_long_outlined,
                                                size: r.hero,
                                                color: r.blue,
                                              ),
                                            ),
                                            SizedBox(height: r.space),
                                            Text(
                                              books.isEmpty
                                                  ? r.empty
                                                  : items.isEmpty
                                                  ? r.noEntries
                                                  : r.nothing,
                                              style: context.fonts.titleMedium,
                                              textAlign: TextAlign.center,
                                            ),
                                            if (books.isEmpty || items.isEmpty)
                                              Text(
                                                books.isEmpty
                                                    ? r.hint
                                                    : r.guide,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: r.muted,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                );
                              }
                              final b = book ?? visible[i - 1];
                              final e = book == null ? null : rows[i - 1];
                              final value = e == null
                                  ? Totals(b.entries).net
                                  : BigInt.from(e.value);
                              final color = value.isNegative ? r.red : r.green;
                              final label = e == null
                                  ? b.name
                                  : e.note.isNotEmpty
                                  ? e.note
                                  : e.category.isNotEmpty
                                  ? e.category
                                  : e.value > 0
                                  ? r.income
                                  : r.expense;
                              return Padding(
                                padding: EdgeInsets.only(bottom: r.space),
                                child: Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(r.radius),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => e == null
                                        ? context.pushNamed(
                                            bookRoute,
                                            pathParameters: {'id': '${b.id}'},
                                          )
                                        : edit(context, book: b, entry: e),
                                    child: Padding(
                                      padding: EdgeInsets.all(r.radius),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: r.light,
                                            child: Icon(
                                              e == null
                                                  ? Icons.book_outlined
                                                  : e.value > 0
                                                  ? Icons.south_west
                                                  : Icons.north_east,
                                              color: e == null ? r.blue : color,
                                            ),
                                          ),
                                          SizedBox(width: r.space),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  label,
                                                  style:
                                                      context.fonts.titleMedium,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  e == null
                                                      ? r.count(
                                                          b.entries.length,
                                                        )
                                                      : [
                                                          r.date(e.date),
                                                          e.mode,
                                                          if (e
                                                                  .note
                                                                  .isNotEmpty &&
                                                              e
                                                                  .category
                                                                  .isNotEmpty)
                                                            e.category,
                                                        ].join(' · '),
                                                  style:
                                                      context.fonts.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(width: r.small),
                                          Flexible(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    r.money(value),
                                                    style: context
                                                        .fonts
                                                        .titleMedium
                                                        ?.copyWith(
                                                          color: color,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                  ),
                                                ),
                                                if (e != null)
                                                  Text(
                                                    '${r.balance} ${r.money(running[e.id]!)}',
                                                    style:
                                                        context.fonts.bodySmall,
                                                    textAlign: TextAlign.end,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (e == null)
                                            const Icon(Icons.chevron_right),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(r.space),
                          child: Row(
                            children: book == null
                                ? [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: () => edit(context),
                                        label: Text(r.create),
                                        icon: const Icon(Icons.add),
                                      ),
                                    ),
                                  ]
                                : [
                                    for (final plus in [true, false]) ...[
                                      if (!plus) SizedBox(width: r.space),
                                      Expanded(
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: plus
                                                ? r.green
                                                : r.red,
                                          ),
                                          onPressed: () => edit(
                                            context,
                                            book: book,
                                            income: plus,
                                          ),
                                          child: Text(
                                            plus ? r.income : r.expense,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
  }
}

class Summary extends StatelessWidget {
  final Totals totals;
  final bool all;
  const Summary(this.totals, this.all, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.all(r.pad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [r.ink, r.blue],
          end: Alignment.bottomRight,
          begin: Alignment.topLeft,
        ),
        borderRadius: BorderRadius.circular(r.pad),
      ),
      child: DefaultTextStyle(
        style: context.fonts.bodyMedium!.copyWith(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(all ? r.overall : r.balance),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                r.money(totals.net),
                style: TextStyle(fontSize: r.hero, fontWeight: FontWeight.bold),
              ),
            ),
            Divider(height: r.hero, color: Colors.white24),
            Row(
              children: [
                for (final plus in [true, false])
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plus ? '↙  ${r.income}' : '↗  ${r.expense}',
                          style: TextStyle(color: plus ? r.mint : r.peach),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            r.money(plus ? totals.income : totals.expense),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: r.radius,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
