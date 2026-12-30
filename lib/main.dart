import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/custom_nav_drawer.dart';
import 'core/custom_nav_rail.dart';
import 'core/theme.dart';
import 'features/feeds/feed_home_screen.dart';
import 'features/library/library_provider.dart';
import 'features/library/library_screen.dart';
import 'services/storage_boxes.dart';

// ==========================================
// APP ENTRY POINT & THEME CONFIGURATION
// ==========================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await StorageBoxes.init();
  runApp(const ProviderScope(child: RssReaderApp()));
}

class RssReaderApp extends ConsumerWidget {
  const RssReaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch user theme mode (system, light, dark) and typography theme preferences
    final currentTypography = ref.watch(typographyThemeProvider);
    final currentColorTheme = ref.watch(colorThemeProvider);
    final currentThemeMode = ref.watch(themeModeProvider);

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
      home: const MainLayoutScreen(),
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
