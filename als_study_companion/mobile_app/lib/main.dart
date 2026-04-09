import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:backend_services/backend_services.dart'
    show SupabaseDatabaseService, SyncService;
import 'package:shared_core/shared_core.dart';
import 'core/services/connectivity_service.dart';
import 'core/database/database_helper.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/biometric_service.dart';
import 'core/services/secure_credential_storage.dart';
import 'core/sync/background_sync_service.dart';
import 'core/theme/theme_provider.dart';
import 'firebase_options.dart';
import 'shared/viewmodels/auth_viewmodel.dart';
import 'shared/viewmodels/sync_viewmodel.dart';
import 'student/viewmodels/lesson_viewmodel.dart';
import 'student/viewmodels/quiz_viewmodel.dart';
import 'student/viewmodels/progress_viewmodel.dart';
import 'student/viewmodels/download_viewmodel.dart';
import 'student/viewmodels/progress_export_viewmodel.dart';
import 'student/viewmodels/bookmark_viewmodel.dart';
import 'teacher/viewmodels/teacher_lesson_viewmodel.dart';
import 'teacher/viewmodels/video_upload_viewmodel.dart';
import 'teacher/viewmodels/quiz_creator_viewmodel.dart';
import 'teacher/viewmodels/student_monitor_viewmodel.dart';
import 'teacher/viewmodels/session_viewmodel.dart';
import 'teacher/viewmodels/announcement_viewmodel.dart';
import 'shared/views/role_selection_view.dart';
import 'shared/views/login_view.dart';
import 'shared/views/email_verification_view.dart';
import 'shared/views/teacher_pending_approval_view.dart';
import 'shared/views/student_registration_view.dart';
import 'shared/views/teacher_registration_view.dart';
import 'shared/views/profile_view.dart';
import 'shared/views/settings_view.dart';
import 'student/views/student_dashboard_view.dart';
import 'student/views/student_lessons_view.dart';
import 'student/views/student_lesson_detail_view.dart';
import 'student/views/student_progress_view.dart';
import 'student/views/student_downloads_view.dart';
import 'student/views/student_quiz_view.dart';
import 'teacher/views/teacher_dashboard_view.dart';
import 'teacher/views/teacher_lessons_view.dart';
import 'teacher/views/teacher_lesson_create_view.dart';
import 'teacher/views/teacher_students_view.dart';
import 'teacher/views/teacher_sessions_view.dart';
import 'teacher/views/teacher_announcements_view.dart';
import 'teacher/views/teacher_session_create_view.dart';
import 'teacher/views/teacher_announcement_create_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from .env file
  await dotenv.load(fileName: '.env');

  // Initialize local database
  await DatabaseHelper.instance.database;

  // Supabase credentials from .env file
  final supabaseUrl =
      dotenv.env['SUPABASE_URL'] ?? 'https://nxymazqupvhaulqifnnj.supabase.co';
  final supabaseAnonKey =
      dotenv.env['SUPABASE_ANON_KEY'] ??
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im54eW1henF1cHZoYXVscWlmbm5qIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQxMjg5ODYsImV4cCI6MjA4OTcwNDk4Nn0.Pn8O1XPOpFuBRdPptAJMSoQjmkflJnHRpUf3UU5I9Ps';

  // Initialize Firebase
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  // Initialize Supabase
  try {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: false,
    );
  } catch (e) {
    debugPrint('Supabase initialization failed: $e');
  }

  // Initialize Background Sync
  try {
    await BackgroundSyncService.initialize();
  } catch (e) {
    debugPrint('Background sync initialization failed: $e');
  }

  runApp(const ALSStudyCompanionApp());
}

class ALSStudyCompanionApp extends StatelessWidget {
  const ALSStudyCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ConnectivityService>(
          create: (_) => ConnectivityService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider<FirebaseAuthService>(create: (_) => FirebaseAuthService()),
        Provider<BiometricService>(create: (_) => BiometricService()),
        Provider<SecureCredentialStorage>(
          create: (_) => SecureCredentialStorage(),
        ),
        Provider<SupabaseDatabaseService>(
          create: (_) => SupabaseDatabaseService(),
        ),
        Provider<SyncService>(
          create: (context) => SyncService(
            databaseService: context.read<SupabaseDatabaseService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => AuthViewModel(
            authService: context.read<FirebaseAuthService>(),
            db: DatabaseHelper.instance,
            biometricService: context.read<BiometricService>(),
            credentialStorage: context.read<SecureCredentialStorage>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              SyncViewModel(syncService: context.read<SyncService>()),
        ),
        ChangeNotifierProvider(create: (_) => LessonViewModel()),
        ChangeNotifierProvider(create: (_) => QuizViewModel()),
        ChangeNotifierProvider(create: (_) => ProgressViewModel()),
        ChangeNotifierProvider(create: (_) => DownloadViewModel()),
        ChangeNotifierProvider(create: (_) => ProgressExportViewModel()),
        ChangeNotifierProvider(create: (_) => BookmarkViewModel()),
        ChangeNotifierProvider(create: (_) => TeacherLessonViewModel()),
        ChangeNotifierProvider(create: (_) => VideoUploadViewModel()),
        ChangeNotifierProvider(create: (_) => QuizCreatorViewModel()),
        ChangeNotifierProvider(create: (_) => StudentMonitorViewModel()),
        ChangeNotifierProvider(create: (_) => SessionViewModel()),
        ChangeNotifierProvider(create: (_) => AnnouncementViewModel()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'ALS Study Companion',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: _getThemeMode(themeProvider.themeMode),
            home: const SplashScreen(),
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/role-selection':
                  return _FadePageRoute(child: const RoleSelectionView());
                case '/login':
                  return _FadePageRoute(child: const LoginView());
                case '/email-verification':
                  return _SlidePageRoute(child: const EmailVerificationView());
                case '/teacher-pending':
                  return _FadePageRoute(
                    child: const TeacherPendingApprovalView(),
                  );
                case '/student-register':
                  return _SlidePageRoute(
                    child: const StudentRegistrationView(),
                  );
                case '/teacher-register':
                  return _SlidePageRoute(
                    child: const TeacherRegistrationView(),
                  );
                case '/student-dashboard':
                  return _FadePageRoute(child: const StudentDashboardView());
                case '/teacher-dashboard':
                  return _FadePageRoute(child: const TeacherDashboardView());
                case '/profile':
                  return _SlidePageRoute(child: const ProfileView());
                case '/settings':
                  return _SlidePageRoute(child: const SettingsView());
                default:
                  return _FadePageRoute(child: const SplashScreen());
              }
            },
          );
        },
      ),
    );
  }
}

ThemeMode _getThemeMode(AppThemeMode mode) {
  switch (mode) {
    case AppThemeMode.light:
      return ThemeMode.light;
    case AppThemeMode.dark:
      return ThemeMode.dark;
    case AppThemeMode.system:
      return ThemeMode.system;
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _loadingController;
  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _loadingRotation;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _textController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _loadingController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoRotation = Tween<double>(
      begin: -0.5,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeOut));
    _textOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeIn));
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
        );
    _loadingRotation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _loadingController, curve: Curves.linear),
    );

    _startAnimations();
    _navigateAfterSplash();
  }

  void _startAnimations() {
    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _textController.forward();
    });
  }

  Future<void> _navigateAfterSplash() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    final authVm = context.read<AuthViewModel>();

    int waitCount = 0;
    while (!authVm.isAuthenticated &&
        authVm.currentUser == null &&
        waitCount < 20) {
      await Future.delayed(const Duration(milliseconds: 100));
      waitCount++;
      if (!mounted) return;
    }

    if (!mounted) return;

    if (authVm.isAuthenticated && authVm.currentUser != null) {
      if (authVm.needsEmailVerification) {
        Navigator.of(context).pushReplacementNamed('/email-verification');
      } else if (authVm.needsTeacherApproval) {
        Navigator.of(context).pushReplacementNamed('/teacher-pending');
      } else {
        final targetRoute = authVm.currentRole == UserRole.student
            ? '/student-dashboard'
            : '/teacher-dashboard';
        Navigator.of(context).pushReplacementNamed(targetRoute);
      }
    } else {
      Navigator.of(
        context,
      ).pushReplacement(_FadePageRoute(child: const RoleSelectionView()));
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _loadingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1565C0),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _logoController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _logoScale.value,
                  child: Transform.rotate(
                    angle: _logoRotation.value,
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.school, size: 80, color: Colors.white),
              ),
            ),
            const SizedBox(height: 32),
            FadeTransition(
              opacity: _textOpacity,
              child: SlideTransition(
                position: _textSlide,
                child: Column(
                  children: [
                    Text(
                      'ALS Study Companion',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your Learning Journey Starts Here',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),
            AnimatedBuilder(
              animation: _loadingRotation,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _loadingRotation.value * 2 * 3.14159,
                  child: child,
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white30, width: 3),
                ),
                child: Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;

  _FadePageRoute({required this.child})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      );
}

class _SlidePageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;

  _SlidePageRoute({required this.child})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => child,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      );
}
