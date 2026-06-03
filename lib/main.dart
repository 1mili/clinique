import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'screens/login_screen.dart';
import 'screens/app_shell.dart';
import 'services/push_service.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedTheme = prefs.getString('themeMode') ?? 'system';
  themeModeNotifier.value = switch (savedTheme) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  final savedLocale = prefs.getString('locale') ?? 'en';
  localeNotifier.value = Locale(savedLocale);
  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  } catch (e) {
    runApp(CliniqueChatApp(initError: e.toString()));
    return;
  }
  PushNotificationService().init();
  runApp(const CliniqueChatApp());
}

class CliniqueChatApp extends StatelessWidget {
  final String? initError;
  const CliniqueChatApp({super.key, this.initError});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (_, mode, child) => ValueListenableBuilder<Locale>(
        valueListenable: localeNotifier,
        builder: (_, locale, child) => MaterialApp(
          title: 'Clinique Chat',
          debugShowCheckedModeBanner: false,
          theme: AppConfig.lightTheme,
          darkTheme: AppConfig.darkTheme,
          themeMode: mode,
          locale: locale,
          supportedLocales: AppConfig.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: initError != null
              ? Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text('Failed to connect: $initError'),
                    ),
                  ),
                )
              : const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checkedSession = false;
  bool _hasSession = false;

  @override
  void initState() {
    super.initState();
    _checkInitialSession();
  }

  void _checkInitialSession() {
    final session = Supabase.instance.client.auth.currentSession;
    _hasSession = session != null;
    _checkedSession = true;
  }

  @override
  Widget build(BuildContext context) {
    if (!_checkedSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ??
            (_hasSession ? Supabase.instance.client.auth.currentSession : null);
        if (session != null) return const AppShell();
        return const LoginScreen();
      },
    );
  }
}
