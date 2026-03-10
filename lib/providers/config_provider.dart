import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/config_service.dart';

/// Provider untuk mengelola state konfigurasi aplikasi
/// Menggunakan ChangeNotifier agar bisa di-listen oleh UI
class ConfigProvider extends ChangeNotifier {
  final ConfigService _configService = ConfigService();
  
  AppConfig _config = AppConfig.defaultConfig();
  bool _isLoading = true;
  String? _error;

  /// Getter untuk akses config dari UI
  AppConfig get config => _config;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  /// Convenience getters untuk tema
  AppTheme get theme => _config.theme;
  AppFeatures get features => _config.features;
  
  /// Getter untuk nama-nama
  String get appName => _config.appName;
  String get schoolName => _config.schoolName;
  String get tagline => _config.tagline;
  String get location => _config.location;
  
  /// Apakah maintenance mode aktif
  bool get isMaintenanceMode => _config.maintenanceMode;
  String get maintenanceMessage => _config.maintenanceMessage;

  /// Inisialisasi - dipanggil saat app start
  Future<void> initialize() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _config = await _configService.getConfig();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _config = AppConfig.defaultConfig();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refresh konfigurasi dari server
  Future<void> refresh() async {
    try {
      _config = await _configService.forceRefresh();
      _error = null;
    } catch (e) {
      _error = e.toString();
      // Tetap gunakan config yang sudah ada
    }
    notifyListeners();
  }

  /// Clear cache dan refresh
  Future<void> clearCacheAndRefresh() async {
    await _configService.clearCache();
    await refresh();
  }

  /// Helper untuk dapat Color dari hex string
  static Color hexToColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    return Color(int.parse(hex, radix: 16));
  }

  /// Dapatkan ThemeData untuk MaterialApp
  ThemeData getThemeData() {
    final appTheme = _config.theme;
    
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: appTheme.primaryColor,
      scaffoldBackgroundColor: appTheme.backgroundColor,
      colorScheme: ColorScheme.dark(
        primary: appTheme.primaryColor,
        secondary: appTheme.secondaryColor,
        surface: appTheme.surfaceColor,
        error: appTheme.errorColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: appTheme.textPrimaryColor,
        onError: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: hexToColor('#0D2D4A'), // deep
        foregroundColor: appTheme.textPrimaryColor,
        elevation: 0,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: hexToColor('#0D2D4A'),
        selectedItemColor: appTheme.secondaryColor,
        unselectedItemColor: hexToColor('#5AAAC8'),
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: appTheme.primaryColor,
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
        fillColor: hexToColor('#0D2D4A'),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hexToColor('#0E5A80').withOpacity(0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hexToColor('#0E5A80').withOpacity(0.4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: appTheme.primaryColor,
            width: 1.5,
          ),
        ),
        labelStyle: TextStyle(color: appTheme.textSecondaryColor),
        hintStyle: TextStyle(color: hexToColor('#5AAAC8')),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: appTheme.textPrimaryColor,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: appTheme.textPrimaryColor,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: appTheme.textPrimaryColor,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: appTheme.textPrimaryColor,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: TextStyle(
          color: appTheme.textPrimaryColor,
        ),
        bodyMedium: TextStyle(
          color: appTheme.textSecondaryColor,
        ),
        bodySmall: TextStyle(
          color: appTheme.textSecondaryColor,
        ),
      ),
    );
  }
}

