import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'dashboard.dart';
import 'data.dart';

Future<void> runReservationApp() async {
  WidgetsFlutterBinding.ensureInitialized();

  final lock = SingleInstanceGuard();
  final acquired = await lock.acquire();
  if (!acquired) {
    exit(0);
  }

  if (_supportsWindowManager) {
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      title: kAppTitle,
      minimumSize: Size(960, 600),
      size: Size(1280, 760),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.setPreventClose(true);
      await windowManager.show();
      await windowManager.focus();
      await windowManager.maximize();
    });
  }

  final settingsStore = DashboardConfigStore();
  final settings = await settingsStore.load();
  final controller = ReservationController(
    apiClient: ReserveApiClient(),
    settingsStore: settingsStore,
    startupService: WindowsStartupService(),
    initialSettings: settings,
  );

  runApp(ReservationApp(controller: controller, instanceGuard: lock));
  unawaited(controller.initialize());
}

bool get _supportsWindowManager =>
    !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

class ReservationApp extends StatefulWidget {
  const ReservationApp({
    super.key,
    required this.controller,
    required this.instanceGuard,
  });

  final ReservationController controller;
  final SingleInstanceGuard instanceGuard;

  @override
  State<ReservationApp> createState() => _ReservationAppState();
}

class _ReservationAppState extends State<ReservationApp> with WindowListener {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _allowClose = false;
  bool _cleanupStarted = false;

  @override
  void initState() {
    super.initState();
    if (_supportsWindowManager) {
      windowManager.addListener(this);
    }
  }

  @override
  void dispose() {
    if (!_cleanupStarted) {
      shutdownLog('State.dispose triggered fallback cleanup');
      unawaited(_cleanupAppResources());
    }
    if (_supportsWindowManager) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  Future<void> onWindowClose() async {
    if (_allowClose) {
      shutdownLog('onWindowClose ignored because close is already allowed');
      return;
    }
    final context = _navigatorKey.currentContext;
    if (context == null) {
      shutdownLog('onWindowClose aborted: navigator context is null');
      return;
    }
    final closeStopwatch = Stopwatch()..start();
    shutdownLog('onWindowClose start');
    final shouldClose =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认退出'),
            content: const Text('退出后将停止自动刷新，确定关闭看板吗？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('退出'),
              ),
            ],
          ),
        ) ??
        false;
    if (!shouldClose) {
      shutdownLog(
        'onWindowClose canceled by user after ${closeStopwatch.elapsedMilliseconds}ms',
      );
      return;
    }
    shutdownLog(
      'onWindowClose confirmed after ${closeStopwatch.elapsedMilliseconds}ms',
    );
    _allowClose = true;
    shutdownLog('cleanup start');
    await _cleanupAppResources();
    shutdownLog(
      'cleanup finished after ${closeStopwatch.elapsedMilliseconds}ms, destroying window',
    );
    await windowManager.destroy();
    shutdownLog(
      'windowManager.destroy finished in ${closeStopwatch.elapsedMilliseconds}ms',
    );
  }

  Future<void> _cleanupAppResources() async {
    if (_cleanupStarted) {
      shutdownLog('cleanup skipped: already started');
      return;
    }
    final cleanupStopwatch = Stopwatch()..start();
    _cleanupStarted = true;
    shutdownLog('cleanup resources start');
    widget.controller.dispose();
    shutdownLog(
      'cleanup controller disposed in ${cleanupStopwatch.elapsedMilliseconds}ms',
    );
    await widget.instanceGuard.release();
    shutdownLog(
      'cleanup resources finished in ${cleanupStopwatch.elapsedMilliseconds}ms',
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: kAppTitle,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Microsoft YaHei',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFFFFFFF),
          border: OutlineInputBorder(),
        ),
      ),
      home: DashboardScreen(controller: widget.controller),
    );
  }
}
