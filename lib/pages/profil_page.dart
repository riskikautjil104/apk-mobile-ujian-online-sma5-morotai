import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';
import '../widgets/shimmer_skeleton.dart';

// ProfilPage tidak punya Scaffold/AppBar sendiri
// karena sudah dirender di dalam IndexedStack DashboardPage
class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _profil;

  @override
  void initState() {
    super.initState();
    _fetchProfil();
  }

  Future<void> _fetchProfil() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        setState(() => _profil = data['data']);
      } else {
        setState(() => _error = 'Gagal memuat profil');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  // ── Edit Profil ──
  void _showEditDialog() {
    final nameCtrl = TextEditingController(text: _profil?['name'] ?? '');
    final phoneCtrl = TextEditingController(text: _profil?['phone'] ?? '');
    bool saving = false;

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MorotaiColors.ocean,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: MorotaiColors.shallows.withOpacity(0.4),
              ),
              boxShadow: [
                BoxShadow(
                  color: MorotaiColors.lagoon.withOpacity(0.15),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('✏️', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    const Text(
                      'Edit Profil',
                      style: TextStyle(
                        color: MorotaiColors.textWhite,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: MorotaiColors.shallows.withOpacity(0.3),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: MorotaiColors.textMuted,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Nama
                const Text(
                  'Nama',
                  style: TextStyle(
                    color: MorotaiColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(
                    color: MorotaiColors.textWhite,
                    fontSize: 14,
                  ),
                  decoration: _dialogInputDecor(
                    'Nama lengkap',
                    Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 14),

                // Telepon
                const Text(
                  'Telepon',
                  style: TextStyle(
                    color: MorotaiColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(
                    color: MorotaiColors.textWhite,
                    fontSize: 14,
                  ),
                  decoration: _dialogInputDecor(
                    'Nomor telepon',
                    Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving
                            ? null
                            : () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MorotaiColors.textMuted,
                          side: BorderSide(
                            color: MorotaiColors.shallows.withOpacity(0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                setDialogState(() => saving = true);
                                await _updateProfil(
                                  ctx,
                                  nameCtrl.text.trim(),
                                  phoneCtrl.text.trim(),
                                );
                                setDialogState(() => saving = false);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MorotaiColors.lagoon,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Simpan',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateProfil(
    BuildContext dialogCtx,
    String name,
    String phone,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final res = await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'name': name, 'phone': phone}),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 &&
          (data['success'] == true || data['message'] != null)) {
        Navigator.of(dialogCtx).pop();
        await _fetchProfil();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Profil berhasil diperbarui'),
              backgroundColor: MorotaiColors.ocean,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } else {
        _showSnackError('Gagal memperbarui profil');
      }
    } catch (e) {
      _showSnackError('Error: $e');
    }
  }

  void _showSnackError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: MorotaiColors.coral.withOpacity(0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Logout ──
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: MorotaiColors.ocean,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: MorotaiColors.coral.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🚪', style: TextStyle(fontSize: 38)),
              const SizedBox(height: 12),
              const Text(
                'Keluar dari Akun?',
                style: TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Kamu yakin ingin logout?',
                style: TextStyle(color: MorotaiColors.textMuted, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MorotaiColors.textMuted,
                        side: BorderSide(
                          color: MorotaiColors.shallows.withOpacity(0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MorotaiColors.coral,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Logout',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token') ?? '';
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/logout'),
          headers: {'Authorization': 'Bearer $token'},
        );
        await prefs.remove('token');
      } catch (_) {}
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  // ── Build ──
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        color: MorotaiColors.abyssal,
        child: Center(child: ProfilShimmer()),
      );
    }

    if (_error != null) {
      return Container(
        color: MorotaiColors.abyssal,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🌪️', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: MorotaiColors.textMuted),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _fetchProfil,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MorotaiColors.lagoon,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final p = _profil ?? {};
    final name = p['name'] ?? 'Siswa';
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'S';

    return Container(
      color: MorotaiColors.abyssal,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ── Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A5F8A), Color(0xFF0090C8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.15),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.4),
                            width: 2.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      // Tombol edit kecil di pojok avatar
                      GestureDetector(
                        onTap: _showEditDialog,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: MorotaiColors.lagoon,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    p['email'] ?? '-',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.72),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _headerBadge(
                        p['nis'] != null ? 'NIS: ${p['nis']}' : 'Siswa',
                      ),
                      const SizedBox(width: 8),
                      _headerBadge(
                        p['class']?['name'] ?? p['class_name'] ?? '-',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Info Cards ──
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: MorotaiColors.ocean,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: MorotaiColors.shallows.withOpacity(0.35),
                  ),
                ),
                child: Column(
                  children: [
                    _infoRow(Icons.badge_outlined, 'NIS', p['nis'] ?? '-'),
                    _divider(),
                    _infoRow(
                      Icons.phone_outlined,
                      'Telepon',
                      p['phone']?.isNotEmpty == true ? p['phone'] : '-',
                    ),
                    _divider(),
                    _infoRow(
                      Icons.class_outlined,
                      'Kelas',
                      p['class']?['name'] ?? p['class_name'] ?? '-',
                    ),
                    _divider(),
                    _infoRow(Icons.email_outlined, 'Email', p['email'] ?? '-'),
                  ],
                ),
              ),
            ),

            // ── Tombol Edit Profil ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _showEditDialog,
                  icon: const Icon(Icons.edit_rounded, size: 17),
                  label: const Text(
                    'Edit Profil',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MorotaiColors.lagoon,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),

            // ── Tombol Logout ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: const Text(
                    'Keluar',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MorotaiColors.coral.withOpacity(0.12),
                    foregroundColor: MorotaiColors.coral,
                    elevation: 0,
                    side: BorderSide(
                      color: MorotaiColors.coral.withOpacity(0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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

  Widget _headerBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: MorotaiColors.lagoon.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: MorotaiColors.sky, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: MorotaiColors.textDim,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: MorotaiColors.textWhite,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    color: MorotaiColors.shallows.withOpacity(0.2),
    indent: 68,
  );

  InputDecoration _dialogInputDecor(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: MorotaiColors.textDim, fontSize: 13),
      prefixIcon: Icon(icon, color: MorotaiColors.textDim, size: 18),
      filled: true,
      fillColor: MorotaiColors.deep,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MorotaiColors.shallows.withOpacity(0.4)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MorotaiColors.shallows.withOpacity(0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MorotaiColors.lagoon, width: 1.5),
      ),
    );
  }
}
