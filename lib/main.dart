import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/custom_nav_drawer.dart';
import 'core/custom_nav_rail.dart';
import 'core/theme.dart';
import 'features/feeds/feed_home_screen.dart';
import 'features/library/library_provider.dart';
import 'features/library/library_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'services/storage_boxes.dart';

// ==========================================
// APP ENTRY POINT & THEME CONFIGURATION
// ==========================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable edge-to-edge rendering cleanly on Android 15/16 (targetSdk 36).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Uncaught Flutter error: ${details.exceptionAsString()}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Uncaught platform error: $error\n$stack');
    return true;
  };

  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return const _CalmErrorFallback();
    };
  }

  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['@mozilla/readability'],
      'Copyright (c) 2010 Arc90 Inc / Mozilla Contributors\n\n'
      'Licensed under the Apache License, Version 2.0 (the "License"); '
      'you may not use this file except in compliance with the License. '
      'You may obtain a copy of the License at\n\n'
      '    http://www.apache.org/licenses/LICENSE-2.0\n\n'
      'Unless required by applicable law or agreed to in writing, software '
      'distributed under the License is distributed on an "AS IS" BASIS, '
      'WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.',
    );
  });

  await Hive.initFlutter();
  await StorageBoxes.init();
  runApp(const ProviderScope(child: RssReaderApp()));
}

class _CalmErrorFallback extends StatelessWidget {
  const _CalmErrorFallback();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3F0DF),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.article_outlined,
                size: 40,
                color: Color(0xFF5C4B3B),
              ),
              SizedBox(height: 12),
              Text(
                'Something went wrong displaying this section.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F1C18),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Try navigating back or refreshing your feeds.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF5C544B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RssReaderApp extends ConsumerWidget {
  const RssReaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch user theme mode (system, light, dark) and typography theme preferences
    final currentTypography = ref.watch(typographyThemeProvider);
    final currentColorTheme = ref.watch(colorThemeProvider);
    final currentThemeMode = ref.watch(themeModeProvider);
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);

    return MaterialApp(
      title: 'Broadsheet',
      debugShowCheckedModeBanner: false,
      themeMode: currentThemeMode,
      theme: AppTheme.getTheme(
        Brightness.light,
        currentTypography,
        colorTheme: currentColorTheme,
      ),
      darkTheme: AppTheme.getTheme(
        Brightness.dark,
        currentTypography,
        colorTheme: currentColorTheme,
      ),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: onboardingCompleted
          ? const MainLayoutScreen()
          : const OnboardingScreen(),
    );
  }
}

// ==========================================
// RESPONSIVE PRESENTATION LAYER: NAVIGATION
// ==========================================

class MainLayoutScreen extends ConsumerStatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  ConsumerState<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends ConsumerState<MainLayoutScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  bool _isSidebarExpanded = false;

  late final AnimationController _sidebarController;
  late final Animation<double> _widthAnimation;

  final List<Widget> _screens = const [FeedHomeScreen(), LibraryScreen()];

  @override
  void initState() {
    super.initState();
    _sidebarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _widthAnimation = Tween<double>(begin: 72, end: 250).animate(
      CurvedAnimation(parent: _sidebarController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  void _toggleSidebar() {
    setState(() {
      _isSidebarExpanded = !_isSidebarExpanded;
      if (_isSidebarExpanded) {
        _sidebarController.forward();
      } else {
        _sidebarController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth >= 840;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                // --- Collapsible Animated Desktop Sidebar ---
                CustomNavRail(
                  currentIndex: _currentIndex,
                  onIndexChanged: (index) =>
                      setState(() => _currentIndex = index),
                  isSidebarExpanded: _isSidebarExpanded,
                  sidebarController: _sidebarController,
                  widthAnimation: _widthAnimation,
                  onToggleSidebar: _toggleSidebar,
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(
                  child: IndexedStack(index: _currentIndex, children: _screens),
                ),
              ],
            ),
          );
        } else {
          // Mobile layout drawer
          return Scaffold(
            body: IndexedStack(index: _currentIndex, children: _screens),
            drawer: CustomNavDrawer(
              currentIndex: _currentIndex,
              onIndexChanged: (index) => setState(() => _currentIndex = index),
            ),
          );
        }
      },
    );
  }
}
