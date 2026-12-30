import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'application/controller.dart';
import 'data/local.dart';
import 'ui/home.dart';
import 'ui/resources.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  final boundary = GlobalKey();
  final i = args.indexOf('--screenshot');
  runApp(
    ProviderScope(
      overrides: [
        repository.overrideWith((ref) {
          final db = Local();
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: Resources(
        child: RepaintBoundary(key: boundary, child: const DailyApp()),
      ),
    ),
  );
  if (i >= 0 && args.length > i + 1) {
    capture(boundary, args[i + 1]);
  }
}

Future<void> capture(GlobalKey key, String path) async {
  for (var i = 0; i < 120; i++) {
    await WidgetsBinding.instance.endOfFrame;
  }
  final image =
      await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
          .toImage();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final dest = File(path);
  await dest.parent.create(recursive: true);
  await dest.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
  exit(0);
}

class DailyApp extends StatefulWidget {
  const DailyApp({super.key});
  @override
  State<DailyApp> createState() => _App();
}

class _App extends State<DailyApp> {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Home(),
        routes: [
          GoRoute(
            path: bookRoute,
            name: bookRoute,
            builder: (_, s) => Home(id: int.tryParse(s.pathParameters['id']!)),
          ),
        ],
      ),
    ],
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    title: context.r.title,
    theme: context.r.theme,
    routerConfig: router,
  );
}
