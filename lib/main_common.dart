import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/category/category_bloc.dart';
import 'blocs/category/category_event.dart';
import 'blocs/document/document_bloc.dart';
import 'blocs/document/document_event.dart';
import 'blocs/document_form/document_form_bloc.dart';
import 'blocs/profile/profile_bloc.dart';
import 'blocs/profile/profile_event.dart';
import 'blocs/storage/storage_bloc.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/storage_repository.dart';
import 'repositories/user_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_layout.dart';
import 'services/analytics_service.dart';
import 'services/crashlytics_service.dart';
import 'services/preferences_service.dart';

/// Спільна функція ініціалізації застосунку для будь-якого середовища (`dev` / `prod`).
Future<void> bootstrap({required AppConfig config}) async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.setCurrent(config);

  config.log(
    'Ініціалізація DocKeeper: env=${config.appEnv}, '
    'appName="${config.appName}", apiBaseUrl=${config.apiBaseUrl}, '
    'enableLogging=${config.enableLogging}, '
    'tracesSampleRate=${config.sentryTracesSampleRate}',
  );

  // 1. Ініціалізація Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    config.log('Firebase initialization notice: $e');
  }

  // 2. Ініціалізація сервісів аналітики та моніторигу
  AnalyticsService().init();
  CrashlyticsService().init();

  // 3. Ініціалізація локального сховища даних SharedPreferences
  final preferencesService = await PreferencesService.getInstance();

  // 4. Ініціалізація репозиторіїв для роботи з Firebase Auth, Cloud Firestore та Cloud Storage
  final authRepository = AuthRepository();
  final userRepository = FirestoreUserRepository();
  final documentRepository =
      FirestoreDocumentRepository(preferencesService: preferencesService);
  final categoryRepository =
      FirestoreCategoryRepository(preferencesService: preferencesService);
  final storageRepository = createStorageRepository();

  await SentryFlutter.init(
    (options) {
      options.dsn =
          'https://4ae3f00b2dca5faf9b580f79395c9553@o4512383832948736.ingest.de.sentry.io/4512383857786961';
      options.environment = config.appEnv;
      options.tracesSampleRate = config.sentryTracesSampleRate;
      options.debug = config.enableLogging;
    },
    appRunner: () => runApp(
      DocKeeperRoot(
        config: config,
        preferencesService: preferencesService,
        authRepository: authRepository,
        userRepository: userRepository,
        documentRepository: documentRepository,
        categoryRepository: categoryRepository,
        storageRepository: storageRepository,
      ),
    ),
  );
}

/// Кореневий віджет, що налаштовує Dependency Injection через MultiRepositoryProvider
/// та ініціалізує BLoC-компоненти застосунку через MultiBlocProvider.
class DocKeeperRoot extends StatelessWidget {
  final AppConfig config;
  final PreferencesService preferencesService;
  final AuthRepository authRepository;
  final UserRepository userRepository;
  final DocumentRepository documentRepository;
  final CategoryRepository categoryRepository;
  final StorageRepository storageRepository;

  const DocKeeperRoot({
    super.key,
    required this.config,
    required this.preferencesService,
    required this.authRepository,
    required this.userRepository,
    required this.documentRepository,
    required this.categoryRepository,
    required this.storageRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppConfig>.value(value: config),
        RepositoryProvider<PreferencesService>.value(value: preferencesService),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<UserRepository>.value(value: userRepository),
        RepositoryProvider<DocumentRepository>.value(value: documentRepository),
        RepositoryProvider<CategoryRepository>.value(value: categoryRepository),
        RepositoryProvider<StorageRepository>.value(value: storageRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authRepository: context.read<AuthRepository>(),
              preferencesService: context.read<PreferencesService>(),
              userRepository: context.read<UserRepository>(),
            )..add(const AuthCheckRequested()),
          ),
          BlocProvider<DocumentBloc>(
            create: (context) => DocumentBloc(
              documentRepository: context.read<DocumentRepository>(),
              storageRepository: context.read<StorageRepository>(),
            )..add(const LoadDocuments()),
          ),
          BlocProvider<CategoryBloc>(
            create: (context) => CategoryBloc(
              categoryRepository: context.read<CategoryRepository>(),
            )..add(const LoadCategories()),
          ),
          BlocProvider<ProfileBloc>(
            create: (context) => ProfileBloc(
              authRepository: context.read<AuthRepository>(),
              preferencesService: context.read<PreferencesService>(),
              userRepository: context.read<UserRepository>(),
            )..add(const LoadProfileEvent()),
          ),
          BlocProvider<DocumentFormBloc>(
            create: (context) => DocumentFormBloc(
              documentRepository: context.read<DocumentRepository>(),
            ),
          ),
          BlocProvider<StorageBloc>(
            create: (context) => StorageBloc(
              storageRepository: context.read<StorageRepository>(),
            ),
          ),
        ],
        child: DocKeeperApp(config: config),
      ),
    );
  }
}

class DocKeeperApp extends StatefulWidget {
  final AppConfig config;

  const DocKeeperApp({
    super.key,
    required this.config,
  });

  @override
  State<DocKeeperApp> createState() => _DocKeeperAppState();
}

class _DocKeeperAppState extends State<DocKeeperApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<PreferencesService>();
    _themeMode = prefs.getThemeMode();
  }

  void _updateThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
    context.read<PreferencesService>().setThemeMode(mode);
    context.read<ProfileBloc>().add(ChangeThemeModeEvent(mode));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${widget.config.appName} — Менеджер особистих документів',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      navigatorObservers: [
        if (AnalyticsService().navigatorObserver != null)
          AnalyticsService().navigatorObserver!,
        SentryNavigatorObserver(),
      ],
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        if (!widget.config.showEnvBanner) return child;
        return Banner(
          message: widget.config.environmentLabel,
          location: BannerLocation.topStart,
          color: Colors.deepOrange.shade700,
          child: child,
        );
      },
      home: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            // Завантаження персональних колекцій користувача з Firestore після входу
            context.read<DocumentBloc>().add(const LoadDocuments());
            context.read<CategoryBloc>().add(const LoadCategories());
            context.read<ProfileBloc>().add(const LoadProfileEvent());
          }
        },
        builder: (context, state) {
          if (state is AuthLoading && state is! Authenticated) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (state is Authenticated) {
            return MainLayout(
              currentThemeMode: _themeMode,
              onThemeModeChanged: _updateThemeMode,
            );
          }

          return const LoginScreen();
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => MainLayout(
              currentThemeMode: _themeMode,
              onThemeModeChanged: _updateThemeMode,
            ),
      },
    );
  }
}
