import 'package:flutter/material.dart';
import 'package:mobile_sma_5/pages/ujian_cetak_page.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/ujian_detail_page.dart';
import 'pages/ujian_hasil_page.dart';
import 'pages/onboarding_page.dart';
import 'config/morotai_colors.dart';
import 'config/app_config.dart';
import 'services/config_service.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final ConfigService _configService = ConfigService();
  AppConfig _config = AppConfig.defaultConfig();
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    try {
      final config = await _configService.getConfig();
      if (mounted) {
        setState(() {
          _config = config;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _config = AppConfig.defaultConfig();
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loading
    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Shimmer.fromColors(
          baseColor: MorotaiColors.deep,
          highlightColor: MorotaiColors.shimmer,
          period: Duration(milliseconds: 1500),
          child: _LoadingScreen(),
        ),
      );
    }

    // Error or no config - gunakan default
    final config = _config;

    // Maintenance mode
    if (config.maintenanceMode) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: MorotaiColors.abyssal,
        ),
        home: _MaintenanceScreen(message: config.maintenanceMessage),
      );
    }

    // Normal app - gunakan default jika null
    final appName = _config.appName ?? 'SIMORO';

    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: LoginPage(),
      routes: {
        '/dashboard': (context) => DashboardPage(),
        '/onboarding': (context) => OnboardingPage(),
        '/ujian-detail': (context) => UjianDetailPage(),
        '/ujian-hasil': (context) => UjianHasilPage(),
        '/ujian-cetak': (context) => const UjianCetakPage(),
      },
    );
  }

  ThemeData _buildSafeTheme() {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: MorotaiColors.abyssal,
      colorScheme: ColorScheme.dark(
        primary: MorotaiColors.lagoon,
        secondary: MorotaiColors.sky,
        surface: MorotaiColors.ocean,
        error: MorotaiColors.coral,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: MorotaiColors.deep,
        foregroundColor: MorotaiColors.textWhite,
        elevation: 0,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: MorotaiColors.deep,
        selectedItemColor: MorotaiColors.sky,
        unselectedItemColor: MorotaiColors.textDim,
        type: BottomNavigationBarType.fixed,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MorotaiColors.lagoon,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  ThemeData _buildTheme(AppConfig? config) {
    config = config ?? AppConfig.defaultConfig();
    final theme = config.theme ?? AppTheme.defaultTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: theme.backgroundColor ?? Colors.black,
      colorScheme: ColorScheme.dark(
        primary: theme.primaryColor ?? Colors.blue,
        secondary: theme.secondaryColor ?? Colors.blueGrey,
        surface: theme.surfaceColor ?? Colors.grey,
        error: theme.errorColor ?? Colors.red,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: MorotaiColors.deep,
        foregroundColor: theme.textPrimaryColor ?? Colors.white,
        elevation: 0,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: MorotaiColors.deep,
        selectedItemColor: theme.secondaryColor ?? Colors.blueGrey,
        unselectedItemColor: MorotaiColors.textDim,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.primaryColor ?? Colors.blue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MorotaiColors.deep,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: MorotaiColors.shallows.withOpacity(0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: MorotaiColors.shallows.withOpacity(0.4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.primaryColor, width: 1.5),
        ),
        labelStyle: TextStyle(color: theme.textSecondaryColor ?? Colors.grey),
        hintStyle: TextStyle(color: MorotaiColors.textDim),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Shimmer Logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MorotaiColors.deep.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 24),
            // Shimmer Title
            Container(
              width: 160,
              height: 36,
              decoration: BoxDecoration(
                color: MorotaiColors.deep.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 8),
            // Shimmer Subtitle
            Container(
              width: 140,
              height: 16,
              decoration: BoxDecoration(
                color: MorotaiColors.deep.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 32),
            // Shimmer Bar
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: MorotaiColors.deep.withOpacity(0.3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShimmerLoading extends StatelessWidget {
  const ShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: [
          MorotaiColors.shallows.withOpacity(0.0),
          MorotaiColors.shimmer.withOpacity(0.6),
          MorotaiColors.shallows.withOpacity(0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(bounds),
      child: AnimatedBuilder(
        animation: AnimationController(
          vsync: Navigator.of(context).context as TickerProviderStateMixin,
          duration: Duration(milliseconds: 1500),
        )..repeat(),
        builder: (context, child) => _LoadingScreen(),
      ),
    );
  }
}

class _MaintenanceScreen extends StatelessWidget {
  final String message;

  const _MaintenanceScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MorotaiColors.ocean,
                  border: Border.all(
                    color: MorotaiColors.warning.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Text('🔧', style: TextStyle(fontSize: 45)),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Maintenance',
                style: TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message.isNotEmpty ? message : 'Sedang ada pembaruan sistem.',
                style: const TextStyle(
                  color: MorotaiColors.textMuted,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
