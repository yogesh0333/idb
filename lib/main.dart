import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import 'design.dart';
import 'home.dart';
import 'log_controller.dart';
import 'visits.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  runApp(
    MaterialApp(
      title: 'Fieldlog',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: forest,
          primary: forest,
          surface: paper,
          onSurface: ink,
        ),
        scaffoldBackgroundColor: paper,
        dividerColor: line,
        appBarTheme: const AppBarTheme(
          backgroundColor: paper,
          surfaceTintColor: paper,
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: forest,
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const Fieldlog(),
    ),
  );
}

class Fieldlog extends StatefulWidget {
  const Fieldlog({super.key});

  @override
  State<Fieldlog> createState() => _FieldlogState();
}

class _FieldlogState extends State<Fieldlog> {
  late final AppLifecycleListener lifecycle;
  StreamSubscription<List<ConnectivityResult>>? connection;
  Timer? timer;
  LogController? log;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: resume);
    open();
  }

  Future<void> open() async {
    setState(() => failed = false);
    try {
      final store = await VisitStore.open(databaseFactory, 'fieldlog.db');
      if (!mounted) return;
      final controller = LogController(store);
      setState(() => log = controller);
      connection = Connectivity().onConnectivityChanged.listen(
        controller.network,
        onError: (_) => controller.network([ConnectivityResult.none]),
      );
      timer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => controller.tick(),
      );
      resume();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> resume() async {
    log?.refresh();
    try {
      final networks = await Connectivity().checkConnectivity();
      if (mounted) log?.network(networks);
    } on PlatformException {
      log?.network([ConnectivityResult.none]);
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    timer?.cancel();
    connection?.cancel();
    log?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (log != null) return Home(log: log!);
    return Scaffold(
      body: Center(
        child: failed
            ? TextButton(
                onPressed: open,
                child: const Text('Couldn’t open local storage. Try again'),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
