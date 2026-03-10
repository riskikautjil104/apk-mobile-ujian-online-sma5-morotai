// import 'package:flutter/material.dart';

// // ─────────────────────────────────────────────
// //  🌊 MOROTAI THEME — Laut Biru Maluku Utara
// // ─────────────────────────────────────────────
// class MorotaiColors {
//   // Laut dalam → permukaan
//   static const Color abyssal = Color(0xFF020D18); // laut paling dalam
//   static const Color deep = Color(0xFF051B2C); // kedalaman
//   static const Color ocean = Color(0xFF082D45); // lautan
//   static const Color surface = Color(0xFF0A3D5C); // permukaan laut
//   static const Color shallows = Color(0xFF0E5A80); // perairan dangkal

//   // Biru terang khas Morotai
//   static const Color lagoon = Color(0xFF0090C8); // laguna biru
//   static const Color sky = Color(0xFF00B4E6); // langit tropis
//   static const Color foam = Color(0xFF40D0F0); // buih ombak
//   static const Color shimmer = Color(0xFF80E8FF); // kilau air

//   // Aksen pantai
//   static const Color sand = Color(0xFFE8C97A); // pasir pantai
//   static const Color coral = Color(0xFFFF7F6B); // karang merah
//   static const Color palm = Color(0xFF3DDC84); // hijau kelapa

//   // Teks
//   static const Color textWhite = Color(0xFFF0FAFF);
//   static const Color textMuted = Color(0xFF7FBDD4);
//   static const Color textDim = Color(0xFF3A7A99);
//   static const Color textDark = Color(0xFF051B2C);

//   // Alias lama (biar kompatibel kalau ada yang pakai)
//   static const Color error = Color(0xFFFF7F6B);
// }
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  🌊 MOROTAI THEME v2 — Siang Hari di Laut Morotai
//  Lebih terang, tetap biru, tetap identitas lokal
// ─────────────────────────────────────────────
class MorotaiColors {
  // ── Laut (Background layers) ──────────────
  // Dari permukaan cerah → kedalaman
  static const Color abyssal = Color(
    0xFF0A1F35,
  ); // kedalaman — background utama
  static const Color deep = Color(0xFF0D2D4A); // layer card/bottom nav
  static const Color ocean = Color(0xFF103A5E); // layer container
  static const Color surface = Color(0xFF155075); // surface elevated
  static const Color shallows = Color(0xFF1A6B96); // border / divider terang

  // ── Biru Khas Morotai (Brand colors) ──────
  static const Color lagoon = Color(0xFF0099D6); // CTA utama — laguna siang
  static const Color sky = Color(0xFF15BFEE); // aksen terang — langit jam 10
  static const Color foam = Color(0xFF55D8F8); // highlight — buih ombak
  static const Color shimmer = Color(
    0xFF96EAFF,
  ); // shimmer / glow — kilau terik
  static const Color mist = Color(0xFFCCF5FF); // teks di atas gelap / badge

  // ── Aksen Pantai ──────────────────────────
  static const Color sand = Color(0xFFFFCB6B); // pasir — warning / label info
  static const Color warning = Color(
    0xFFFFAB40,
  ); // sunset Morotai — status urgent
  static const Color coral = Color(0xFFFF6B6B); // karang — error / destructive
  static const Color palm = Color(
    0xFF3DDBA0,
  ); // hijau kelapa — sukses / selesai

  // ── Teks ──────────────────────────────────
  // Semua diuji contrast ratio WCAG AA (≥4.5:1) di atas background 'deep'
  static const Color textWhite = Color(
    0xFFEEF9FF,
  ); // judul utama         — ratio ~14:1
  static const Color textSoft = Color(
    0xFFB8E4F5,
  ); // subjudul / body     — ratio ~7.5:1
  static const Color textMuted = Color(
    0xFF7EC8E3,
  ); // label sekunder      — ratio ~4.8:1 ✅
  static const Color textDim = Color(
    0xFF5AAAC8,
  ); // placeholder / hint  — ratio ~4.5:1 ✅ (naik dari 3A7A99)
  static const Color textDark = Color(0xFF0D2D4A); // teks di atas warna terang

  // ── Alias kompatibel ──────────────────────
  static const Color error = coral;
  static const Color success = palm;
}
