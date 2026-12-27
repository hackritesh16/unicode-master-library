import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_settings_provider.dart';
import 'shared/widgets/glass_widgets.dart';

void main() {
  runApp(const ProviderScope(child: UnicodeMasterApp()));
}

class UnicodeMasterApp extends ConsumerStatefulWidget {
  const UnicodeMasterApp({super.key});

  @override
  ConsumerState<UnicodeMasterApp> createState() => _UnicodeMasterAppState();
}

class _UnicodeMasterAppState extends ConsumerState<UnicodeMasterApp> {
  late final GoRouter _router = createRouter();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    return MaterialApp.router(
      title: 'Unicode Master Library',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildAppTheme(),
      themeMode: settings.themeMode,
      routerConfig: _router,
      // One ambient backdrop behind every route, including routes outside the
      // bottom-navigation shell (Combining Lab, Symbols, Collections).
      builder: (context, child) =>
          GlassBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}
