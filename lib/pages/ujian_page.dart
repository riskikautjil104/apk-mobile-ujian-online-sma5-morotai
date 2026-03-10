import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';

// UjianPage tidak punya Scaffold/AppBar sendiri
// karena sudah dirender di dalam IndexedStack DashboardPage
class UjianPage extends StatefulWidget {
  @override
  State<UjianPage> createState() => _UjianPageState();
}

class _UjianPageState extends State<UjianPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loadingAktif = true;
  bool _loadingRiwayat = true;
  bool _isRefreshing = false;
  List<dynamic> _ujianAktif = [];
  List<dynamic> _riwayat = [];
  String? _errorAktif;
  String? _errorRiwayat;
  
  // Timer for real-time refresh
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchAktif();
    _fetchRiwayat();
    _startRefreshTimer();
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _autoRefresh();
      }
    });
  }

  Future<void> _autoRefresh() async {
    if (_isRefreshing) return;
    if (!mounted) return;
    
    setState(() => _isRefreshing = true);
    
    await Future.wait([
      _fetchAktif(silent: true),
      _fetchRiwayat(silent: true),
    ]);
    
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    // Auto-refresh when tab changes
    _autoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> _fetchAktif({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loadingAktif = true;
        _errorAktif = null;
      });
    }
    try {
      final token = await _getToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/aktif'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        setState(() => _ujianAktif = data['data']);
      } else {
        if (!silent) setState(() => _errorAktif = 'Gagal memuat ujian aktif');
      }
    } catch (e) {
      if (!silent) setState(() => _errorAktif = 'Error: $e');
    } finally {
      if (!silent) setState(() => _loadingAktif = false);
    }
  }

  Future<void> _fetchRiwayat({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loadingRiwayat = true;
        _errorRiwayat = null;
      });
    }
    try {
      final token = await _getToken();
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/riwayat'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        setState(() => _riwayat = data['data']);
      } else {
        if (!silent) setState(() => _errorRiwayat = 'Gagal memuat riwayat');
      }
    } catch (e) {
      if (!silent) setState(() => _errorRiwayat = 'Error: $e');
    } finally {
      if (!silent) setState(() => _loadingRiwayat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrap dengan Container biasa — BUKAN Scaffold
    return Container(
      color: MorotaiColors.abyssal,
      child: Column(
        children: [
          // Tab bar
          Container(
            color: MorotaiColors.deep,
            child: TabBar(
              controller: _tabController,
              indicatorColor: MorotaiColors.sky,
              indicatorWeight: 3,
              labelColor: MorotaiColors.sky,
              unselectedLabelColor: MorotaiColors.textDim,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 13,
              ),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🎯  Aktif'),
                      if (_isRefreshing) ...[
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              MorotaiColors.sky.withOpacity(0.7),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('📜  Riwayat'),
                      if (_isRefreshing) ...[
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              MorotaiColors.sky.withOpacity(0.7),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildAktifTab(), _buildRiwayatTab()],
            ),
          ),
        ],
      ),
    );
  }

  // ── TAB AKTIF ──
  Widget _buildAktifTab() {
    if (_loadingAktif) return _loadingWidget('Memuat ujian aktif...');
    if (_errorAktif != null) return _errorWidget(_errorAktif!, _fetchAktif);
    if (_ujianAktif.isEmpty) {
      return _emptyWidget(
        '🏖️',
        'Tidak Ada Ujian Aktif',
        'Santai dulu, belum ada ujian nih 🌴',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchAktif,
      color: MorotaiColors.sky,
      backgroundColor: MorotaiColors.ocean,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        itemCount: _ujianAktif.length,
        itemBuilder: (ctx, i) => _buildAktifCard(_ujianAktif[i], i),
      ),
    );
  }

  // ── TAB RIWAYAT ──
  Widget _buildRiwayatTab() {
    if (_loadingRiwayat) return _loadingWidget('Memuat riwayat...');
    if (_errorRiwayat != null)
      return _errorWidget(_errorRiwayat!, _fetchRiwayat);
    if (_riwayat.isEmpty) {
      return _emptyWidget(
        '📭',
        'Belum Ada Riwayat',
        'Selesaikan ujian pertamamu! 💪',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchRiwayat,
      color: MorotaiColors.sky,
      backgroundColor: MorotaiColors.ocean,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        itemCount: _riwayat.length,
        itemBuilder: (ctx, i) => _buildRiwayatCard(_riwayat[i]),
      ),
    );
  }

  // ── CARD UJIAN AKTIF ──
  Widget _buildAktifCard(Map<String, dynamic> ujian, int index) {
    final colors = [
      [MorotaiColors.sky, MorotaiColors.foam],
      [MorotaiColors.lagoon, MorotaiColors.sky],
      [MorotaiColors.foam, const Color(0xFF00D4FF)],
      [const Color(0xFF0072AA), MorotaiColors.lagoon],
    ];
    final c = colors[index % colors.length];
    final c1 = c[0];
    final c2 = c[1];

    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        Navigator.pushNamed(context, '/ujian-detail', arguments: ujian);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c1.withOpacity(0.25)),
          boxShadow: [
            BoxShadow(
              color: c1.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Left bar
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [c1, c2],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [c1.withOpacity(0.2), c2.withOpacity(0.15)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c1.withOpacity(0.3)),
                      ),
                      child: Center(
                        child: Text(
                          _getEmoji(ujian['mapel'] ?? ''),
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ujian['nama'] ?? '-',
                            style: const TextStyle(
                              color: MorotaiColors.textWhite,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ujian['mapel'] ?? '-',
                            style: const TextStyle(
                              color: MorotaiColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              _chip(
                                Icons.schedule_rounded,
                                ujian['jam_mulai'] ?? '-',
                                c1,
                              ),
                              const SizedBox(width: 6),
                              _chip(
                                Icons.timer_outlined,
                                '${ujian['durasi'] ?? '?'} mnt',
                                MorotaiColors.sand,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c1, c2]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: c1.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.east_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── CARD RIWAYAT ──
  Widget _buildRiwayatCard(Map<String, dynamic> item) {
    // Handle both 'nilai' (API response) and 'score' (fallback)
    final scoreValue = item['nilai'] ?? item['score'];
    final score = scoreValue == '-' || scoreValue == null
        ? null
        : (scoreValue is num
              ? scoreValue
              : int.tryParse(scoreValue.toString()));

    final scoreColor = score == null
        ? MorotaiColors.textMuted
        : (score as num) >= 80
        ? MorotaiColors.palm
        : (score as num) >= 60
        ? MorotaiColors.sand
        : MorotaiColors.coral;

    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        Navigator.pushNamed(context, '/ujian-hasil', arguments: item);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MorotaiColors.shallows.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: MorotaiColors.shallows.withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: MorotaiColors.shallows.withOpacity(0.3),
                ),
              ),
              child: Center(
                child: Text(
                  _getEmoji(item['mapel'] ?? item['subject'] ?? ''),
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['nama'] ?? item['exam_title'] ?? '-',
                    style: const TextStyle(
                      color: MorotaiColors.textWhite,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: MorotaiColors.textDim,
                        size: 11,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item['tanggal'] ?? '-',
                        style: const TextStyle(
                          color: MorotaiColors.textDim,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: MorotaiColors.palm.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: MorotaiColors.palm.withOpacity(0.25),
                      ),
                    ),
                    child: Text(
                      item['status'] ?? 'Selesai',
                      style: const TextStyle(
                        color: MorotaiColors.palm,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  score != null ? '$score' : '-',
                  style: TextStyle(
                    color: scoreColor,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Nilai',
                  style: const TextStyle(
                    color: MorotaiColors.textDim,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ──
  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 10),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingWidget(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: const AlwaysStoppedAnimation<Color>(
                MorotaiColors.sky,
              ),
              backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            style: const TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorWidget(String msg, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🌪️', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 10),
            Text(
              msg,
              style: const TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onRetry,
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

  Widget _emptyWidget(String emoji, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 50)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: MorotaiColors.textWhite,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: MorotaiColors.textMuted,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _getEmoji(String mapel) {
    final m = mapel.toLowerCase();
    if (m.contains('mat')) return '📐';
    if (m.contains('fis')) return '⚛️';
    if (m.contains('kim')) return '🧪';
    if (m.contains('bio')) return '🌿';
    if (m.contains('ipa')) return '🔬';
    if (m.contains('ips') || m.contains('sejar')) return '🗺️';
    if (m.contains('ing')) return '🇬🇧';
    if (m.contains('ind')) return '🇮🇩';
    if (m.contains('agam')) return '☪️';
    if (m.contains('pjok') || m.contains('olah')) return '⚽';
    if (m.contains('seni')) return '🎨';
    if (m.contains('tik') || m.contains('info') || m.contains('komp'))
      return '💻';
    if (m.contains('ekonom')) return '📈';
    if (m.contains('geo')) return '🌏';
    return '📝';
  }
}
