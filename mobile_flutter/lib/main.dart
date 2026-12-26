import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'state/health_store.dart';
import 'theme/app_theme.dart';
import 'widgets/auth_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HealthApp());
}

/// Root widget for Health App with unified Clinical Teal theme, Name + Phone
/// onboarding authentication, bilingual EN/NE support, and offline-ready store.
class HealthApp extends StatefulWidget {
  const HealthApp({
    super.key,
    this.store,
  });

  /// Optional injected store (used for deterministic widget tests or previews).
  final HealthStore? store;

  @override
  State<HealthApp> createState() => _HealthAppState();
}

class _HealthAppState extends State<HealthApp> {
  late final HealthStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? HealthStore();
    _store.initialize();
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final Widget homeWidget;
        if (_store.isLoading) {
          homeWidget = const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        } else if (!_store.isAuthenticated) {
          homeWidget = AuthScreen(store: _store);
        } else {
          homeWidget = HomeShell(store: _store);
        }

        return MaterialApp(
          title: _store.strings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: _store.themeMode,
          home: homeWidget,
        );
      },
    );
  }
}
