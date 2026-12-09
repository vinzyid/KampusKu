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
import 'services/api_client.dart';
import 'services/assistant_service.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/holiday_service.dart';
import 'services/local_db_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final settings = await SettingsService.create();
  runApp(KampusKuApp(settings: settings));
}

class KampusKuApp extends StatefulWidget {
  const KampusKuApp({super.key, required this.settings});

  final SettingsService settings;

  @override
  State<KampusKuApp> createState() => _KampusKuAppState();
}

class _KampusKuAppState extends State<KampusKuApp> {
  late final LocalDbService _localDb = LocalDbService();
  late final FirestoreService _firestore = FirestoreService();
  late final AuthService _authService = AuthService();
  late final ApiClient _api = ApiClient(() => widget.settings.backendUrl, _authService.idToken);
  late final AuthProvider _auth = AuthProvider(_authService, _firestore, _localDb, widget.settings);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: _localDb),
        Provider(create: (_) => HolidayService(_localDb)),
        Provider(create: (_) => AssistantService(_api)),
        ChangeNotifierProvider(create: (_) => SettingsProvider(widget.settings)),
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProxyProvider<AuthProvider, ScheduleProvider>(
          create: (_) => ScheduleProvider(_firestore, _localDb),
          update: (_, auth, schedule) => schedule!..bindUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TaskProvider>(
          create: (_) => TaskProvider(_firestore, _localDb),
          update: (_, auth, tasks) => tasks!..bindUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, AssistantProvider>(
          create: (context) => AssistantProvider(context.read<AssistantService>()),
          update: (_, auth, assistant) => assistant!..bindUser(auth.uid),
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
