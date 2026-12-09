import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/assistant_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/task_provider.dart';
import 'routes.dart';
import 'screens/setup_error_screen.dart';
import 'services/assistant_service.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/holiday_service.dart';
import 'services/local_db_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final settings = await SettingsService.create();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(SetupErrorApp(error: e.toString()));
    return;
  }

  runApp(KampusKuApp(settings: settings));
}

class KampusKuApp extends StatelessWidget {
  const KampusKuApp({super.key, required this.settings});

  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    final localDb = LocalDbService();
    final firestore = FirestoreService();
    final auth = AuthService();

    return MultiProvider(
      providers: [
        Provider.value(value: localDb),
        Provider(create: (_) => HolidayService(localDb)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(settings)),
        ChangeNotifierProvider(create: (_) => AuthProvider(auth, firestore, localDb)),
        ChangeNotifierProxyProvider<AuthProvider, ScheduleProvider>(
          create: (_) => ScheduleProvider(firestore, localDb),
          update: (_, authState, schedule) => schedule!..bindUser(authState.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TaskProvider>(
          create: (_) => TaskProvider(firestore, localDb),
          update: (_, authState, tasks) => tasks!..bindUser(authState.uid),
        ),
        ChangeNotifierProvider(
          create: (context) => AssistantProvider(
            AssistantService(auth, () => context.read<SettingsProvider>().backendUrl),
          ),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, prefs, _) => MaterialApp(
          title: 'KampusKu',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: prefs.themeMode,
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          initialRoute: AppRoutes.root,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }
}
