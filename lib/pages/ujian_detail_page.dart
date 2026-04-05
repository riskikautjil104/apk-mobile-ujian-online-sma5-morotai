import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import '../config/morotai_colors.dart';
import '../config/api_config.dart';

import '../widgets/ck_editor_content.dart';

class UjianDetailPage extends StatefulWidget {
  const UjianDetailPage({super.key});

  @override
  State<UjianDetailPage> createState() => _UjianDetailPageState();
}

class _UjianDetailPageState extends State<UjianDetailPage>
    with TickerProviderStateMixin {
  bool _loadingDetail = true;
  bool _starting = false;
  bool _submitting = false;
  String? _error;

  Map<String, dynamic>? _ujianInfo;
  Map<String, dynamic>? _detail;
  bool _started = false;

  List<dynamic> _questions = [];

  // Key = question_id.toString(), Value = jawaban key (misal "A", "B", "true", atau teks essay)
  final Map<String, String> _answers = {};
  int _currentIndex = 0;

  Timer? _timer;
  int _remainingSeconds = 0;

  late AnimationController _waveController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    // FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ujianInfo == null) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ??
          {};
      _ujianInfo = args;
      if (args.isEmpty || !args.containsKey('id')) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showErrorSnack('Data ujian tidak lengkap');
          Navigator.pop(context);
        });
      } else {
        _fetchDetail();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _waveController.dispose();
    _pulseController.dispose();
    // FlutterWindowManager.clearFlags(FlutterWindowManager.FLAG_SECURE);
    super.dispose();
  }

  // ── Parse options: API kirim {"A":"teks","B":"teks",...} sebagai String JSON ──
  // Return Map<String, String> key → label display ("A" → "hewan liar")
  Map<String, String> _parseOptionsMap(dynamic raw) {
    if (raw == null) return {};

    // Kalau sudah Map
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
    }

    // Kalau String JSON
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
        }
        // Kalau ternyata array ["teks1","teks2"]
        if (decoded is List) {
          const labels = ['A', 'B', 'C', 'D', 'E'];
          final map = <String, String>{};
          for (int i = 0; i < decoded.length; i++) {
            final key = i < labels.length ? labels[i] : '$i';
            map[key] = decoded[i].toString();
          }
          return map;
        }
      } catch (_) {}
    }

    // Fallback: List langsung
    if (raw is List) {
      const labels = ['A', 'B', 'C', 'D', 'E'];
      final map = <String, String>{};
      for (int i = 0; i < raw.length; i++) {
        final key = i < labels.length ? labels[i] : '$i';
        map[key] = raw[i].toString();
      }
      return map;
    }

    return {};
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _loadingDetail = true;
      _error = null;
    });
    try {
      final token = await _getToken();
      final id = _ujianInfo?['id'] ?? 0;
      if (id == 0) {
        setState(() => _error = 'ID ujian tidak valid');
        _loadingDetail = false;
        return;
      }
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        final detail = data['data'];
        final remainingFromApi = detail['remaining_seconds'];
        final durasi = _ujianInfo!['durasi'] ?? detail['duration'] ?? 0;

        setState(() {
          _detail = detail;
          _questions = _detail!['questions'] ?? [];
          _remainingSeconds = remainingFromApi != null
              ? (remainingFromApi is int
                    ? remainingFromApi
                    : remainingFromApi.toInt())
              : durasi * 60;
        });
      } else {
        setState(() => _error = data['message'] ?? 'Gagal memuat detail ujian');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _loadingDetail = false);
    }
  }

  Future<void> _mulaiUjian() async {
    setState(() => _starting = true);
    try {
      final token = await _getToken();
      final id = _ujianInfo?['id'] ?? 0;
      if (id == 0) {
        _showErrorSnack('ID ujian tidak valid');
        return;
      }
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id/mulai'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        await _fetchDetail();
      }
      setState(() => _started = true);
      _startTimer();
    } catch (e) {
      _showErrorSnack('Gagal memulai ujian: $e');
    } finally {
      setState(() => _starting = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds <= 0) {
        t.cancel();
        _submitUjian(autoSubmit: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  Future<void> _submitUjian({bool autoSubmit = false}) async {
    if (!autoSubmit) {
      final unanswered = _questions.length - _answers.length;
      if (unanswered > 0) {
        final confirmed = await _showConfirmDialog(
          '⚠️ Masih Ada Soal Kosong',
          '$unanswered soal belum dijawab.\nYakin ingin submit sekarang?',
          'Submit Saja',
          MorotaiColors.sand,
        );
        if (confirmed != true) return;
      } else {
        final confirmed = await _showConfirmDialog(
          '✅ Submit Ujian',
          'Semua soal sudah dijawab.\nYakin ingin mengumpulkan jawaban?',
          'Ya, Submit',
          MorotaiColors.lagoon,
        );
        if (confirmed != true) return;
      }
    }

    _timer?.cancel();
    setState(() => _submitting = true);

    try {
      final token = await _getToken();
      final id = _ujianInfo?['id'] ?? 0;
      if (id == 0) {
        _showErrorSnack('ID ujian tidak valid');
        setState(() => _submitting = false);
        return;
      }

      // Format: {"answers": {"1": "A", "2": "teks essay"}}
      // Key = question id (String), Value = jawaban key atau teks
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id/submit'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'answers': _answers}),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        _showHasilDialog();
      } else {
        _showErrorSnack(data['message'] ?? 'Gagal submit');
        setState(() => _submitting = false);
      }
    } catch (e) {
      _showErrorSnack('Error: $e');
      setState(() => _submitting = false);
    }
  }

  void _showHasilDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: MorotaiColors.ocean,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: MorotaiColors.lagoon.withOpacity(0.4)),
            boxShadow: [
              BoxShadow(
                color: MorotaiColors.lagoon.withOpacity(0.2),
                blurRadius: 32,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎉', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 14),
              const Text(
                'Ujian Selesai!',
                style: TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Jawaban kamu sudah berhasil dikumpulkan.\nTunggu pengumuman nilai ya! 🌊',
                style: TextStyle(
                  color: MorotaiColors.textMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MorotaiColors.lagoon,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Kembali ke Dashboard',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(
    String title,
    String body,
    String confirmLabel,
    Color confirmColor,
  ) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: MorotaiColors.ocean,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: MorotaiColors.shallows.withOpacity(0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: MorotaiColors.textWhite,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: const TextStyle(
                  color: MorotaiColors.textMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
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
                        backgroundColor: confirmColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        confirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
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
  }

  void _showErrorSnack(String msg) {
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

  String get _timerText {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _timerColor {
    if (_remainingSeconds <= 60) return MorotaiColors.coral;
    if (_remainingSeconds <= 300) return MorotaiColors.sand;
    return MorotaiColors.sky;
  }

  // ══════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      appBar: _buildAppBar(),
      body: _loadingDetail
          ? _loadingWidget()
          : _error != null
          ? _errorWidget()
          : !_started
          ? _buildPraUjian()
          : _buildSoalView(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final nama = _ujianInfo?['nama'] ?? _ujianInfo?['title'] ?? 'Detail Ujian';
    return AppBar(
      backgroundColor: MorotaiColors.deep,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_rounded,
          color: MorotaiColors.textWhite,
          size: 20,
        ),
        onPressed: () {
          if (_started && !_submitting) {
            _showConfirmDialog(
              '🚪 Keluar dari Ujian?',
              'Progress kamu akan tersimpan.\nKamu bisa lanjutkan nanti jika diizinkan.',
              'Keluar',
              MorotaiColors.coral,
            ).then((v) {
              if (v == true && mounted) Navigator.pop(context);
            });
          } else {
            Navigator.pop(context);
          }
        },
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nama,
            style: const TextStyle(
              color: MorotaiColors.textWhite,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            _ujianInfo?['mapel'] ?? _ujianInfo?['subject'] ?? '',
            style: const TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      actions: _started
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, __) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _timerColor.withOpacity(
                        0.12 + 0.06 * _pulseController.value,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _timerColor.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_rounded, color: _timerColor, size: 13),
                        const SizedBox(width: 5),
                        Text(
                          _timerText,
                          style: TextStyle(
                            color: _timerColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ]
          : null,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: MorotaiColors.shallows.withOpacity(0.25),
        ),
      ),
    );
  }

  // ── PRA UJIAN ──
  Widget _buildPraUjian() {
    final ujian = _ujianInfo ?? {};
    // Support both key formats (from list vs detail API)
    final durasi = ujian['durasi'] ?? _detail?['duration'] ?? 0;
    final jamMulai = ujian['jam_mulai'] ?? '-';
    final jamSelesai = ujian['jam_selesai'] ?? '-';
    final jumlahSoal = _questions.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Hero card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0A5F8A),
                  Color(0xFF0090C8),
                  Color(0xFF00B4E6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: MorotaiColors.lagoon.withOpacity(0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -10,
                  bottom: -10,
                  child: AnimatedBuilder(
                    animation: _waveController,
                    builder: (_, __) => CustomPaint(
                      size: const Size(100, 48),
                      painter: _WavePainter(
                        _waveController.value,
                        Colors.white.withOpacity(0.08),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -14,
                  top: -14,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        ujian['mapel'] ?? ujian['subject'] ?? '-',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ujian['nama'] ?? ujian['title'] ?? '-',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _infoChip(Icons.timer_rounded, '$durasi menit'),
                        if (jamMulai != '-')
                          _infoChip(
                            Icons.schedule_rounded,
                            '$jamMulai – $jamSelesai',
                          ),
                        if (jumlahSoal > 0)
                          _infoChip(Icons.quiz_rounded, '$jumlahSoal soal'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Panduan
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: MorotaiColors.ocean,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: MorotaiColors.shallows.withOpacity(0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.info_outline_rounded,
                      color: MorotaiColors.sky,
                      size: 17,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Panduan Ujian',
                      style: TextStyle(
                        color: MorotaiColors.textWhite,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _guideItem(
                  '📱',
                  'Jangan keluar dari aplikasi selama ujian berlangsung',
                ),
                _guideItem('⏱️', 'Ujian akan otomatis submit saat waktu habis'),
                _guideItem(
                  '✅',
                  'Pastikan semua soal sudah dijawab sebelum submit',
                ),
                _guideItem('🌐', 'Pastikan koneksi internet stabil'),
                _guideItem(
                  '🏝️',
                  'Kerjakan dengan jujur, semangat anak Morotai!',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _starting ? null : _mulaiUjian,
              style: ElevatedButton.styleFrom(
                backgroundColor: MorotaiColors.lagoon,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _starting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow_rounded, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Mulai Ujian Sekarang',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideItem(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── SOAL VIEW ──
  Widget _buildSoalView() {
    if (_questions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('📭', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text(
              'Tidak ada soal ditemukan',
              style: TextStyle(color: MorotaiColors.textMuted, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final q = _questions[_currentIndex] as Map<String, dynamic>;
    final qId = q['id'].toString();
    final answered = _answers.length;
    final total = _questions.length;
    final progress = total > 0 ? answered / total : 0.0;

    return Column(
      children: [
        // Progress bar
        Container(
          color: MorotaiColors.deep,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Soal ${_currentIndex + 1} / $total',
                    style: const TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$answered dijawab',
                    style: TextStyle(
                      color: answered == total
                          ? MorotaiColors.palm
                          : MorotaiColors.sky,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progress == 1.0 ? MorotaiColors.palm : MorotaiColors.sky,
                  ),
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ),

        // Soal content
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge nomor + tipe
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [MorotaiColors.lagoon, MorotaiColors.sky],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          '${_currentIndex + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MorotaiColors.sky.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: MorotaiColors.sky.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        _getTipeLabel(q['type'] ?? ''),
                        style: const TextStyle(
                          color: MorotaiColors.sky,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Teks soal
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MorotaiColors.ocean,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: MorotaiColors.shallows.withOpacity(0.35),
                    ),
                  ),
                  child: GestureDetector(
  onLongPress: () {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.lock_rounded, color: Colors.white, size: 16),
            SizedBox(width: 8),
            Text('Soal tidak bisa disalin 🔒'),
          ],
        ),
        backgroundColor: MorotaiColors.coral.withOpacity(0.9),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  },
  child: CkEditorContent(html: q['question_text'] ?? '-'),
),
                ),
                const SizedBox(height: 14),

                // Jawaban
                ..._buildJawaban(q, qId),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),

        _buildNavBar(total),
      ],
    );
  }

  // ── Dispatch tipe soal ──
  List<Widget> _buildJawaban(Map<String, dynamic> q, String qId) {
    final type = q['type']?.toString() ?? '';
    if (type == 'multiple_choice') {
      final optionsMap = _parseOptionsMap(q['options']);
      if (optionsMap.isEmpty) {
        return [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              '⚠️ Tidak ada pilihan jawaban',
              style: TextStyle(color: MorotaiColors.textMuted),
            ),
          ),
        ];
      }
      return _buildPilihanGanda(optionsMap, qId);
    } else if (type == 'true_false') {
      return _buildTrueFalse(qId);
    } else {
      return [_buildEssay(qId)];
    }
  }

  // optionsMap: {"A": "hewan liar", "B": "hewan kaki 2", ...}
  // _answers[qId] menyimpan KEY ("A", "B", dst) → dikirim ke API
  List<Widget> _buildPilihanGanda(Map<String, String> optionsMap, String qId) {
    return optionsMap.entries.map((entry) {
      final key = entry.key; // "A", "B", "C", "D"
      final text = entry.value; // "hewan liar", dst
      final isSelected = _answers[qId] == key;

      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _answers[qId] = key); // simpan KEY, bukan text
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected
                ? MorotaiColors.lagoon.withOpacity(0.15)
                : MorotaiColors.ocean,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? MorotaiColors.lagoon
                  : MorotaiColors.shallows.withOpacity(0.3),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? MorotaiColors.lagoon
                      : MorotaiColors.shallows.withOpacity(0.2),
                ),
                child: Center(
                  child: Text(
                    key,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : MorotaiColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CkEditorContent(html: text),

                // child: Text(
                //   text,
                //   style: TextStyle(
                //     color: isSelected
                //         ? MorotaiColors.textWhite
                //         : MorotaiColors.textMuted,
                //     fontSize: 14,
                //     fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                //   ),
                // ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: MorotaiColors.lagoon,
                  size: 20,
                ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildTrueFalse(String qId) {
    // Simpan "true" / "false" sebagai string
    return ['true', 'false'].map((val) {
      final isSelected = _answers[qId] == val;
      final label = val == 'true' ? '✅  Benar' : '❌  Salah';
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _answers[qId] = val);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? MorotaiColors.lagoon.withOpacity(0.15)
                : MorotaiColors.ocean,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? MorotaiColors.lagoon
                  : MorotaiColors.shallows.withOpacity(0.3),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child:
                 Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? MorotaiColors.textWhite
                        : MorotaiColors.textMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: MorotaiColors.lagoon,
                  size: 20,
                ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildEssay(String qId) {
    return TextFormField(
      key: ValueKey('essay_$qId'),
      initialValue: _answers[qId] ?? '',
      onChanged: (v) => setState(() {
        if (v.trim().isEmpty) {
          _answers.remove(qId);
        } else {
          _answers[qId] = v.trim();
        }
      }),
      maxLines: 5,
      style: const TextStyle(color: MorotaiColors.textWhite, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Tulis jawaban kamu di sini...',
        hintStyle: const TextStyle(color: MorotaiColors.textDim),
        filled: true,
        fillColor: MorotaiColors.ocean,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: MorotaiColors.shallows.withOpacity(0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: MorotaiColors.shallows.withOpacity(0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MorotaiColors.lagoon, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildNavBar(int total) {
    final isFirst = _currentIndex == 0;
    final isLast = _currentIndex == total - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: MorotaiColors.deep,
        border: Border(
          top: BorderSide(color: MorotaiColors.shallows.withOpacity(0.25)),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isFirst
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        setState(() => _currentIndex--);
                      },
                icon: const Icon(Icons.arrow_back_ios_rounded, size: 13),
                label: const Text('Sebelumnya'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isFirst
                      ? MorotaiColors.textDim
                      : MorotaiColors.sky,
                  side: BorderSide(
                    color: isFirst
                        ? MorotaiColors.shallows.withOpacity(0.2)
                        : MorotaiColors.sky.withOpacity(0.4),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Grid picker
            GestureDetector(
              onTap: _showSoalPicker,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: MorotaiColors.ocean,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: MorotaiColors.shallows.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.grid_view_rounded,
                      color: MorotaiColors.sky,
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_currentIndex + 1}/$total',
                      style: const TextStyle(
                        color: MorotaiColors.sky,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            Expanded(
              child: isLast
                  ? ElevatedButton.icon(
                      onPressed: _submitting ? null : () => _submitUjian(),
                      icon: _submitting
                          ? const SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 15),
                      label: Text(_submitting ? 'Mengirim...' : 'Submit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MorotaiColors.palm,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() => _currentIndex++);
                      },
                      icon: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                      ),
                      label: const Text('Berikutnya'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MorotaiColors.lagoon,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSoalPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: MorotaiColors.ocean,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: MorotaiColors.shallows,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Navigasi Soal',
              style: TextStyle(
                color: MorotaiColors.textWhite,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: _questions.length,
                itemBuilder: (_, i) {
                  final qId = _questions[i]['id'].toString();
                  final isAnswered = _answers.containsKey(qId);
                  final isCurrent = i == _currentIndex;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _currentIndex = i);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? MorotaiColors.lagoon
                            : isAnswered
                            ? MorotaiColors.palm.withOpacity(0.2)
                            : MorotaiColors.shallows.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isCurrent
                              ? MorotaiColors.lagoon
                              : isAnswered
                              ? MorotaiColors.palm.withOpacity(0.5)
                              : MorotaiColors.shallows.withOpacity(0.3),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: isCurrent
                                ? Colors.white
                                : isAnswered
                                ? MorotaiColors.palm
                                : MorotaiColors.textMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(MorotaiColors.lagoon, 'Saat ini'),
                const SizedBox(width: 14),
                _legendDot(MorotaiColors.palm.withOpacity(0.6), 'Dijawab'),
                const SizedBox(width: 14),
                _legendDot(MorotaiColors.shallows.withOpacity(0.4), 'Belum'),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: MorotaiColors.textMuted, fontSize: 11),
        ),
      ],
    );
  }

  String _getTipeLabel(String type) {
    switch (type) {
      case 'multiple_choice':
        return 'Pilihan Ganda';
      case 'true_false':
        return 'Benar / Salah';
      case 'essay':
        return 'Essay';
      default:
        return type.isEmpty ? 'Soal' : type;
    }
  }

  Widget _loadingWidget() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: const AlwaysStoppedAnimation<Color>(
                MorotaiColors.sky,
              ),
              backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Memuat ujian... 🌊',
            style: TextStyle(color: MorotaiColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _errorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🌪️', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchDetail,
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
}

// ── Wave Painter ──
class _WavePainter extends CustomPainter {
  final double progress;
  final Color color;
  _WavePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, size.height * 0.6);
    for (double x = 0; x <= size.width; x++) {
      final y =
          size.height * 0.6 +
          math.sin((x / size.width * 2 * math.pi) + (progress * 2 * math.pi)) *
              size.height *
              0.2;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.progress != progress;
}
