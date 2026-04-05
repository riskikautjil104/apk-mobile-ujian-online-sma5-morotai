import 'package:flutter/material.dart';

/// Model untuk konfigurasi aplikasi yang diambil dari backend
/// Ini memungkinkan perubahan tema, nama app, dan fitur tanpa rebuild APK
class AppConfig {
  final String appName;
  final String schoolName;
  final String tagline;
  final String location;
  final AppTheme theme;
  final AppFeatures features;
  final String version;
  final bool maintenanceMode;
  final String maintenanceMessage;

  AppConfig({
    required this.appName,
    required this.schoolName,
    required this.tagline,
    required this.location,
    required this.theme,
    required this.features,
    required this.version,
    required this.maintenanceMode,
    required this.maintenanceMessage,
  });

  /// Default configuration - digunakan sebagai fallback jika API gagal
  factory AppConfig.defaultConfig() {
    return AppConfig(
      appName: 'SIMORO',
      schoolName: 'SMA 5 Morotai',
      tagline: 'Sistem Ujian Online Morotai',
      location: 'Pulau Morotai, Maluku Utara',
      theme: AppTheme.defaultTheme(),
      features: AppFeatures.defaultFeatures(),
      version: '1.0.0',
      maintenanceMode: false,
      maintenanceMessage: '',
    );
  }

  /// Parse dari JSON response backend
  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      appName: json['app_name']?.toString() ?? 'SIMORO',
      schoolName: json['school_name']?.toString() ?? 'SMA 5',
      tagline: json['tagline']?.toString() ?? 'Sistem Ujian Online',
      location: json['location']?.toString() ?? '',
      theme: json['theme'] != null 
          ? AppTheme.fromJson(json['theme']) 
          : AppTheme.defaultTheme(),
      features: json['features'] != null 
          ? AppFeatures.fromJson(json['features']) 
          : AppFeatures.defaultFeatures(),
      version: json['version']?.toString() ?? '1.0.0',
      maintenanceMode: json['maintenance_mode'] == true,
      maintenanceMessage: json['maintenance_message']?.toString() ?? '',
    );
  }

  /// Convert ke JSON untuk caching
  Map<String, dynamic> toJson() {
    return {
      'app_name': appName,
      'school_name': schoolName,
      'tagline': tagline,
      'location': location,
      'theme': theme.toJson(),
      'features': features.toJson(),
      'version': version,
      'maintenance_mode': maintenanceMode,
      'maintenance_message': maintenanceMessage,
    };
  }
}

/// Konfigurasi tema warna - bisa diubah dari backend
class AppTheme {
  final String primary;
  final String secondary;
  final String background;
  final String surface;
  final String error;
  final String success;
  final String textPrimary;
  final String textSecondary;

  AppTheme({
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.error,
    required this.success,
    required this.textPrimary,
    required this.textSecondary,
  });

  factory AppTheme.defaultTheme() {
    return AppTheme(
      primary: '#0090C8',    // lagoon
      secondary: '#15BFEE',  // sky
      background: '#020D18', // abyssal
      surface: '#082D45',    // ocean
      error: '#FF6B6B',      // coral
      success: '#3DDBA0',   // palm
      textPrimary: '#F0FAFF',
      textSecondary: '#7FBDD4',
    );
  }

  factory AppTheme.fromJson(Map<String, dynamic> json) {
    return AppTheme(
      primary: json['primary']?.toString() ?? '#0090C8',
      secondary: json['secondary']?.toString() ?? '#15BFEE',
      background: json['background']?.toString() ?? '#020D18',
      surface: json['surface']?.toString() ?? '#082D45',
      error: json['error']?.toString() ?? '#FF6B6B',
      success: json['success']?.toString() ?? '#3DDBA0',
      textPrimary: json['text_primary']?.toString() ?? '#F0FAFF',
      textSecondary: json['text_secondary']?.toString() ?? '#7FBDD4',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primary': primary,
      'secondary': secondary,
      'background': background,
      'surface': surface,
      'error': error,
      'success': success,
      'text_primary': textPrimary,
      'text_secondary': textSecondary,
    };
  }

  /// Convert hex string ke Color
  static Color _hexToColor(String? hex) {
    if (hex == null || hex.isEmpty) {
      return const Color(0xFF000000); // fallback ke hitam
    }
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    try {
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return const Color(0xFF000000);
    }
  }

  Color get primaryColor => _hexToColor(primary);
  Color get secondaryColor => _hexToColor(secondary);
  Color get backgroundColor => _hexToColor(background);
  Color get surfaceColor => _hexToColor(surface);
  Color get errorColor => _hexToColor(error);
  Color get successColor => _hexToColor(success);
  Color get textPrimaryColor => _hexToColor(textPrimary);
  Color get textSecondaryColor => _hexToColor(textSecondary);
}

/// Konfigurasi fitur - bisa enable/disable dari backend
class AppFeatures {
  final bool showOnboarding;
  final bool showNotifications;
  final bool enableLocationTracking;

  AppFeatures({
    required this.showOnboarding,
    required this.showNotifications,
    required this.enableLocationTracking,
  });

  factory AppFeatures.defaultFeatures() {
    return AppFeatures(
      showOnboarding: true,
      showNotifications: true,
      enableLocationTracking: true,
    );
  }

  factory AppFeatures.fromJson(Map<String, dynamic> json) {
    return AppFeatures(
      showOnboarding: json['show_onboarding'] == true,
      showNotifications: json['show_notifications'] == true,
      enableLocationTracking: json['enable_location_tracking'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'show_onboarding': showOnboarding,
      'show_notifications': showNotifications,
      'enable_location_tracking': enableLocationTracking,
    };
  }
}

