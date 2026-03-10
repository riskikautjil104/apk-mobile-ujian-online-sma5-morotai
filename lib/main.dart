import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/ujian_detail_page.dart';
import 'pages/ujian_hasil_page.dart';
import 'pages/onboarding_page.dart';
import 'providers/config_provider.dart';
import 'config/morotai_colors.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ConfigProvider()..initialize(),
      child: Consumer<ConfigProvider>(
        builder: (context, configProvider, child) {
          // Tampilkan loading screen dulu selagi ambil config
          if (configProvider.isLoading) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              home: const _LoadingScreen(),
            );
          }

          // Cek maintenance mode
          if (configProvider.isMaintenanceMode) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData.dark().copyWith(
                scaffoldBackgroundColor: MorotaiColors.abyssal,
              ),
              home: _MaintenanceScreen(
                message: configProvider.maintenanceMessage,
              ),
            );
          }

          // Pakai tema dinamis dari config
          return MaterialApp(
            title: configProvider.appName,
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(configProvider),
            initialRoute: configProvider.features.showOnboarding 
                ? '/onboarding' 
                : '/login',
            routes: {
              '/onboarding': (context) => OnboardingPage(),
              '/login': (context) => LoginPage(),
              '/dashboard': (context) => DashboardPage(),
              '/ujian-detail': (context) => UjianDetailPage(),
              '/ujian-hasil': (context) => UjianHasilPage(),
            },
            builder: (context, child) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 600) {
                    return Center(child: Container(width: 600, child: child));
                  }
                  return child!;
                },
              );
            },
          );
        },
      ),
    );
  }

  /// Build tema - kombinasi config dinamis + fallback ke MorotaiColors
  ThemeData _buildTheme(ConfigProvider configProvider) {
    // Coba pakai tema dinamis, fallback ke MorotaiColors kalau gagal
    try {
      final theme = configProvider.getThemeData();
      if (theme != null) return theme;
    } catch (e) {
      print('Gunakan tema default: $e');
    }

    // Tema default (fallback)
    return ThemeData(
      colorScheme: ColorScheme.dark(
        primary: MorotaiColors.lagoon,
        secondary: MorotaiColors.sky,
        surface: MorotaiColors.ocean,
        background: MorotaiColors.abyssal,
        error: MorotaiColors.coral,
      ),
      scaffoldBackgroundColor: MorotaiColors.abyssal,
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: MorotaiColors.deep,
        foregroundColor: MorotaiColors.textWhite,
        elevation: 0,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: MorotaiColors.deep,
        selectedItemColor: MorotaiColors.sky,
        unselectedItemColor: MorotaiColors.textDim,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MorotaiColors.lagoon,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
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
          borderSide: const BorderSide(
            color: MorotaiColors.lagoon,
            width: 1.5,
          ),
        ),
        labelStyle: const TextStyle(color: MorotaiColors.textMuted),
        hintStyle: const TextStyle(color: MorotaiColors.textDim),
      ),
    );
  }
}

/// Loading screen selagi ambil konfigurasi
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo animate
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [MorotaiColors.lagoon, MorotaiColors.foam],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: MorotaiColors.lagoon.withOpacity(0.5),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Center(
                child: Text('🌊', style: TextStyle(fontSize: 45)),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'SIMORO',
              style: TextStyle(
                color: MorotaiColors.textWhite,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Memuat konfigurasi...',
              style: TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(MorotaiColors.sky),
                backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Maintenance screen - tampil kalau server sedang maintenance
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
                message.isNotEmpty 
                    ? message 
                    : 'Sedang ada pembaruan sistem.\nSilakan coba lagi nanti.',
                style: const TextStyle(
                  color: MorotaiColors.textMuted,
                  fontSize: 14,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                '🏝️ Pulau Morotai, Maluku Utara',
                style: TextStyle(
                  color: MorotaiColors.textDim,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
