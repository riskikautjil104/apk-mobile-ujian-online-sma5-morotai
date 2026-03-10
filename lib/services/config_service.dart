import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../config/app_config.dart';

/// Service untuk mengambil konfigurasi dari backend
/// Menggunakan caching agar bisa offline dan lebih cepat
class ConfigService {
  static const String _cacheKey = 'app_config_cache';
  static const String _cacheTimeKey = 'app_config_cache_time';
  static const Duration _cacheExpiry = Duration(hours: 1); // Cache 1 jam

  /// Ambil konfigurasi - prioritas: API > Cache > Default
  Future<AppConfig> getConfig() async {
    try {
      // Coba ambil dari API dulu
      final config = await _fetchFromApi();
      if (config != null) {
        // Simpan ke cache
        await _saveToCache(config);
        return config;
      }
    } catch (e) {
      print('ConfigService: Gagal ambil dari API: $e');
    }

    // Kalau gagal, coba dari cache
    final cached = await _getFromCache();
    if (cached != null) {
      return cached;
    }

    // Kalau tidak ada sama sekali, pakai default
    return AppConfig.defaultConfig();
  }

  /// Ambil konfigurasi dari API backend
  Future<AppConfig?> _fetchFromApi() async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/api/config');
      
      // Kita coba tanpa token dulu (config public)
      // Kalau perlu token, tambahkan headers
      final response = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return AppConfig.fromJson(data['data']);
        }
      }
      
      print('ConfigService: API response status: ${response.statusCode}');
      return null;
    } catch (e) {
      print('ConfigService: Error fetching config: $e');
      return null;
    }
  }

  /// Simpan konfigurasi ke SharedPreferences
  Future<void> _saveToCache(AppConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(config.toJson()));
      await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print('ConfigService: Gagal simpan cache: $e');
    }
  }

  /// Ambil konfigurasi dari cache
  Future<AppConfig?> _getFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_cacheKey);
      final cacheTime = prefs.getInt(_cacheTimeKey);

      if (cachedJson == null || cacheTime == null) {
        return null;
      }

      // Cek apakah cache sudah expired
      final cacheDateTime = DateTime.fromMillisecondsSinceEpoch(cacheTime);
      if (DateTime.now().difference(cacheDateTime) > _cacheExpiry) {
        print('ConfigService: Cache expired');
        return null;
      }

      return AppConfig.fromJson(jsonDecode(cachedJson));
    } catch (e) {
      print('ConfigService: Gagal baca cache: $e');
      return null;
    }
  }

  /// Force refresh - hapus cache dan ambil baru dari API
  Future<AppConfig> forceRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheTimeKey);
    } catch (e) {
      print('ConfigService: Gagal hapus cache: $e');
    }
    return getConfig();
  }

  /// Clear semua cache
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheTimeKey);
    } catch (e) {
      print('ConfigService: Gagal clear cache: $e');
    }
  }
}

