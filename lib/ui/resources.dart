import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Resources extends InheritedWidget {
  const Resources({required super.child, super.key});
  @override
  bool updateShouldNotify(Resources oldWidget) => false;
  final title = 'Daily Ledger',
      books = 'My books',
      create = 'New book',
      rename = 'Rename book',
      remove = 'Delete',
      cancel = 'Cancel',
      save = 'Save',
      name = 'Book name',
      invalidName = 'Enter a unique book name',
      amount = 'Amount (₹)',
      invalidAmount = 'Use a positive amount, up to 12 digits and 2 decimals',
      note = 'Remarks',
      category = 'Category',
      mode = 'Payment mode',
      income = 'Income',
      expense = 'Expense',
      balance = 'Net balance',
      overall = 'Total balance',
      all = 'All',
      entries = 'Entries',
      edit = 'Edit entry',
      search = 'Search entries',
      searchBooks = 'Search books',
      nothing = 'No matches',
      empty = 'Create your first book',
      hint =
          'Separate your personal and business finances. Each book keeps its own running balance.',
      noEntries = 'No entries yet',
      guide = 'Choose Income or Expense below to begin.',
      deleteBook = 'Delete this book and all its entries?',
      deleteEntry = 'Delete this entry?',
      warning = 'This cannot be undone.',
      failure = 'Could not access local data. Please try again.',
      retry = 'Retry',
      local = 'On this device',
      dateLabel = 'Date',
      actions = 'Book options',
      range = 'Filter by date',
      clear = 'Clear date filter';
  final modes = const ['Cash', 'Bank', 'UPI', 'Card', 'Other'];
  final ink = const Color(0xff162949),
      blue = const Color(0xff3155cf),
      green = const Color(0xff007656),
      red = const Color(0xffba364d),
      bg = const Color(0xfff3f6fb),
      light = const Color(0xffe8eeff),
      muted = const Color(0xff596a83),
      mint = const Color(0xff83efd0),
      peach = const Color(0xffffb8ae);
  final maxWidth = 880.0,
      panel = 440.0,
      pad = 20.0,
      space = 12.0,
      small = 6.0,
      radius = 16.0,
      button = 48.0,
      hero = 34.0,
      large = 56.0,
      wide = 620.0;
  String count(int n) => n == 1 ? '1 entry' : '$n entries';
  String date(DateTime d) => DateFormat.yMMMd('en_US').format(d);
  String decimal(BigInt v) =>
      '${v.abs() ~/ BigInt.from(100)}.${(v.abs() % BigInt.from(100)).toString().padLeft(2, '0')}';
  String money(BigInt value) {
    final parts = decimal(value).split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)*\d{3}$)'),
      (m) => '${m[1]},',
    );
    return '${value.isNegative ? '−' : ''}₹$whole.${parts.last}';
  }

  ThemeData get theme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: blue).copyWith(
      primary: blue,
      surface: Colors.white,
      onSurface: ink,
      error: red,
    ),
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: bg,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: Size(0, button),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(space),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(space),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

extension Design on BuildContext {
  Resources get r => dependOnInheritedWidgetOfExactType<Resources>()!;
  TextTheme get fonts => Theme.of(this).textTheme;
}
