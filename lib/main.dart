import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'services/audio.dart';
import 'services/game_store.dart';
import 'ui/home_screen.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = GameStore();
  await store.load();
  unawaited(Audio.instance.init().then((_) => Audio.instance.replay()));
  runApp(AntsApp(store));
  unawaited(store.connect());
}

class AntsApp extends StatefulWidget {
  final GameStore store;
  const AntsApp(this.store, {super.key});

  @override
  State<AntsApp> createState() => _AntsAppState();
}

class _AntsAppState extends State<AntsApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(widget.store.flushCloud());
    if (state == AppLifecycleState.resumed) widget.store.refreshDay();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '개미의 모험',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Palette.orange),
        ),
        // 글자를 아주 크게 쓰는 기기에서도 버튼이 깨지지 않도록 범위를 둔다.
        builder: (context, child) => AnnotatedRegion(
          value: const SystemUiOverlayStyle(
            statusBarColor: Color(0x00000000),
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: Color(0x00000000),
            systemNavigationBarIconBrightness: Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ),
          child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15, child: child!),
        ),
        home: HomeScreen(widget.store),
      );
}
