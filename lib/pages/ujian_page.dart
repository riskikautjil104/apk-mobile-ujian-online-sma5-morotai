import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';
import '../widgets/shimmer_skeleton.dart';

// ─────────────────────────────────────────────
//  RESPONSIVE HELPERS  (mirrors _BP in dashboard)
// ─────────────────────────────────────────────
class _UBP {
  static bool isTablet(BuildContext ctx) =>
      MediaQuery.of(ctx).size.width >= 600;
  static bool isTabletLarge(BuildContext ctx) =>
      MediaQuery.of(ctx).size.width >= 900;
  static bool isLandscape(BuildContext ctx) =>
      MediaQuery.of(ctx).orientation == Orientation.landscape;

  static double hPad(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    if (w >= 1200) return 32.0;
    if (w >= 900) return 28.0;
    if (w >= 600) return 20.0;
    if (w >= 360) return 14.0;
    return 12.0;
  }

  /// For list views: number of columns (1 = list, 2+ = grid)
  static int listColumns(BuildContext ctx) {
    final w = MediaQuery.of(ctx).size.width;
    if (w >= 1200) return 3;
    if (w >= 900) return 2;
    if (w >= 600 && isLandscape(ctx)) return 2;
    return 1;
  }
}

// ─────────────────────────────────────────────
//  MAPEL ICON HELPER  (same as dashboard)
// ─────────────────────────────────────────────
class _MapelIcon {
  static IconData get(String mapel) {
    final m = mapel.toLowerCase();
    if (m.contains('mat')) return Icons.calculate_rounded;
    if (m.contains('fis')) return Icons.science_rounded;
    if (m.contains('kim')) return Icons.biotech_rounded;
    if (m.contains('bio')) return Icons.eco_rounded;
    if (m.contains('ipa')) return Icons.science_rounded;
    if (m.contains('ips') || m.contains('sejar')) return Icons.public_rounded;
    if (m.contains('ing')) return Icons.translate_rounded;
    if (m.contains('ind')) return Icons.menu_book_rounded;
    if (m.contains('agam')) return Icons.mosque_rounded;
    if (m.contains('pjok') || m.contains('olah'))
      return Icons.sports_soccer_rounded;
    if (m.contains('seni')) return Icons.palette_rounded;
    if (m.contains('tik') || m.contains('info') || m.contains('komp')) {
      return Icons.computer_rounded;
    }
    if (m.contains('ekonom')) return Icons.trending_up_rounded;
    if (m.contains('geo')) return Icons.travel_explore_rounded;
    return Icons.assignment_rounded;
  }
}

// UjianPage tidak punya Scaffold/AppBar sendiri
// karena sudah dirender di dalam IndexedStack DashboardPage
class UjianPage extends StatefulWidget {
  const UjianPage({super.key});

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
      if (mounted) _autoRefresh();
    });
  }

  Future<void> _autoRefresh() async {
    if (_isRefreshing || !mounted) return;
    setState(() => _isRefreshing = true);
    await Future.wait([_fetchAktif(silent: true), _fetchRiwayat(silent: true)]);
    if (mounted) setState(() => _isRefreshing = false);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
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

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Container(
      color: MorotaiColors.abyssal,
      child: Column(
        children: [
          _buildTabBar(context),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildAktifTab(context), _buildRiwayatTab(context)],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  TAB BAR  — uses Icons instead of emoji
  // ─────────────────────────────────────────────
  Widget _buildTabBar(BuildContext context) {
    final isTablet = _UBP.isTablet(context);
    return Container(
      color: MorotaiColors.deep,
      child: TabBar(
        controller: _tabController,
        indicatorColor: MorotaiColors.sky,
        indicatorWeight: 3,
        labelColor: MorotaiColors.sky,
        unselectedLabelColor: MorotaiColors.textDim,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: isTablet ? 14 : 13,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: isTablet ? 14 : 13,
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.assignment_turned_in_rounded, size: 16),
                const SizedBox(width: 6),
                const Text('Aktif'),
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
                const Icon(Icons.history_rounded, size: 16),
                const SizedBox(width: 6),
                const Text('Riwayat'),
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
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  TAB AKTIF
  // ─────────────────────────────────────────────
  Widget _buildAktifTab(BuildContext context) {
    if (_loadingAktif) {
      return Padding(
        padding: EdgeInsets.all(_UBP.hPad(context)),
        child: ShimmerList(count: 5),
      );
    }
    if (_errorAktif != null) {
      return _errorWidget(context, _errorAktif!, _fetchAktif);
    }
    if (_ujianAktif.isEmpty) {
      return _emptyWidget(
        context,
        icon: Icons.beach_access_rounded,
        iconColor: MorotaiColors.sand,
        title: 'Tidak Ada Ujian Aktif',
        subtitle: 'Santai dulu, belum ada ujian',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchAktif,
      color: MorotaiColors.sky,
      backgroundColor: MorotaiColors.ocean,
      child: _buildAktifList(context),
    );
  }

  /// Responsive: 1 column on phone, 2 columns on tablet/landscape
  Widget _buildAktifList(BuildContext context) {
    final cols = _UBP.listColumns(context);
    final hPad = _UBP.hPad(context);

    if (cols == 1) {
      return ListView.builder(
        padding: EdgeInsets.all(hPad),
        physics: const BouncingScrollPhysics(),
        itemCount: _ujianAktif.length,
        itemBuilder: (ctx, i) => _buildAktifCard(context, _ujianAktif[i], i),
      );
    }

    // Multi-column grid for tablet/landscape
    return GridView.builder(
      padding: EdgeInsets.all(hPad),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: _UBP.isTabletLarge(context) ? 2.8 : 2.4,
      ),
      itemCount: _ujianAktif.length,
      itemBuilder: (ctx, i) => _buildAktifCard(context, _ujianAktif[i], i),
    );
  }

  // ─────────────────────────────────────────────
  //  TAB RIWAYAT
  // ─────────────────────────────────────────────
  Widget _buildRiwayatTab(BuildContext context) {
    if (_loadingRiwayat) {
      return Padding(
        padding: EdgeInsets.all(_UBP.hPad(context)),
        child: ShimmerList(count: 5),
      );
    }
    if (_errorRiwayat != null) {
      return _errorWidget(context, _errorRiwayat!, _fetchRiwayat);
    }
    if (_riwayat.isEmpty) {
      return _emptyWidget(
        context,
        icon: Icons.inbox_rounded,
        iconColor: MorotaiColors.textMuted,
        title: 'Belum Ada Riwayat',
        subtitle: 'Selesaikan ujian pertamamu!',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchRiwayat,
      color: MorotaiColors.sky,
      backgroundColor: MorotaiColors.ocean,
      child: _buildRiwayatList(context),
    );
  }

  /// Responsive: 1 column on phone, 2–3 columns on tablet/landscape
  Widget _buildRiwayatList(BuildContext context) {
    final cols = _UBP.listColumns(context);
    final hPad = _UBP.hPad(context);

    if (cols == 1) {
      return ListView.builder(
        padding: EdgeInsets.all(hPad),
        physics: const BouncingScrollPhysics(),
        itemCount: _riwayat.length,
        itemBuilder: (ctx, i) => _buildRiwayatCard(context, _riwayat[i]),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(hPad),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: _UBP.isTabletLarge(context) ? 3.2 : 2.8,
      ),
      itemCount: _riwayat.length,
      itemBuilder: (ctx, i) => _buildRiwayatCard(context, _riwayat[i]),
    );
  }

  // ─────────────────────────────────────────────
  //  CARD UJIAN AKTIF
  // ─────────────────────────────────────────────
  Widget _buildAktifCard(
    BuildContext context,
    Map<String, dynamic> ujian,
    int index,
  ) {
    final colors = [
      [MorotaiColors.sky, MorotaiColors.foam],
      [MorotaiColors.lagoon, MorotaiColors.sky],
      [MorotaiColors.foam, const Color(0xFF00D4FF)],
      [const Color(0xFF0072AA), MorotaiColors.lagoon],
    ];
    final c = colors[index % colors.length];
    final c1 = c[0];
    final c2 = c[1];
    final isTablet = _UBP.isTablet(context);
    final iconData = _MapelIcon.get(ujian['mapel'] ?? '');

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
              // Left accent bar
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  isTablet ? 16 : 12,
                  isTablet ? 16 : 12,
                  isTablet ? 16 : 12,
                ),
                child: Row(
                  children: [
                    // Mapel icon box — replaces emoji
                    Container(
                      width: isTablet ? 58 : 50,
                      height: isTablet ? 58 : 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [c1.withOpacity(0.22), c2.withOpacity(0.15)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(isTablet ? 18 : 14),
                        border: Border.all(color: c1.withOpacity(0.3)),
                      ),
                      child: Center(
                        child: Icon(
                          iconData,
                          color: c1,
                          size: isTablet ? 28 : 24,
                        ),
                      ),
                    ),
                    SizedBox(width: isTablet ? 12 : 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ujian['nama'] ?? '-',
                            style: TextStyle(
                              color: MorotaiColors.textWhite,
                              fontSize: isTablet ? 15 : 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ujian['mapel'] ?? '-',
                            style: TextStyle(
                              color: MorotaiColors.textMuted,
                              fontSize: isTablet ? 13 : 11.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Flexible(
                            child: Wrap(
                              spacing: 5,
                              runSpacing: 3,
                              children: [
                                _chip(
                                  Icons.schedule_rounded,
                                  ujian['jam_mulai'] ?? '-',
                                  c1,
                                ),
                                _chip(
                                  Icons.timer_outlined,
                                  '${ujian['durasi'] ?? '?'} mnt',
                                  MorotaiColors.sand,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Arrow button
                    Container(
                      width: isTablet ? 40 : 34,
                      height: isTablet ? 40 : 34,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c1, c2]),
                        borderRadius: BorderRadius.circular(isTablet ? 14 : 11),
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

  // ─────────────────────────────────────────────
  //  CARD RIWAYAT - OPTIMIZED FOR NO OVERFLOW
  // ─────────────────────────────────────────────
  Widget _buildRiwayatCard(BuildContext context, Map<String, dynamic> item) {
    final scoreValue = item['nilai'] ?? item['score'];
    final score = scoreValue == '-' || scoreValue == null
        ? null
        : (scoreValue is num
              ? scoreValue
              : int.tryParse(scoreValue.toString()));

    final scoreColor = score == null
        ? MorotaiColors.textMuted
        : score >= 80
        ? MorotaiColors.palm
        : score >= 60
        ? MorotaiColors.sand
        : MorotaiColors.coral;

    final isTablet = _UBP.isTablet(context);
    final iconData = _MapelIcon.get(item['mapel'] ?? item['subject'] ?? '');

    return InkWell(
      onTap: () {
        HapticFeedback.mediumImpact();
        Navigator.pushNamed(context, '/ujian-hasil', arguments: item);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text('Melihat detail hasil ujian'),
                ],
              ),
              backgroundColor: MorotaiColors.lagoon,
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      },
      onLongPress: () {
        HapticFeedback.heavyImpact();
        Navigator.pushNamed(context, '/ujian-detail', arguments: item);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text('Info detail ujian'),
                ],
              ),
              backgroundColor: MorotaiColors.sky,
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.all(isTablet ? 14 : 10),
        decoration: BoxDecoration(
          color: MorotaiColors.ocean,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MorotaiColors.shallows.withOpacity(0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mapel icon box — replaces emoji
            Container(
              width: isTablet ? 44 : 38,
              height: isTablet ? 44 : 38,
              decoration: BoxDecoration(
                color: MorotaiColors.shallows.withOpacity(0.15),
                borderRadius: BorderRadius.circular(isTablet ? 16 : 13),
                border: Border.all(
                  color: MorotaiColors.shallows.withOpacity(0.3),
                ),
              ),
              child: Center(
                child: Icon(
                  iconData,
                  color: MorotaiColors.sky.withOpacity(0.8),
                  size: isTablet ? 20 : 18,
                ),
              ),
            ),
            SizedBox(width: isTablet ? 12 : 10),
            Flexible(
              fit: FlexFit.loose,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      item['nama'] ?? item['exam_title'] ?? '-',
                      style: TextStyle(
                        color: MorotaiColors.textWhite,
                        fontSize: isTablet ? 14 : 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        color: MorotaiColors.textDim,
                        size: 10,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          item['tanggal'] ?? '-',
                          style: TextStyle(
                            color: MorotaiColors.textDim,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Status badge
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: MorotaiColors.palm.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: MorotaiColors.palm.withOpacity(0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: MorotaiColors.palm,
                          size: 8,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          item['status'] ?? 'Selesai',
                          style: TextStyle(
                            color: MorotaiColors.palm,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Score column
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      score != null ? '$score' : '-',
                      strutStyle: const StrutStyle(height: 0.85),
                      style: TextStyle(
                        color: scoreColor,
                        fontSize: isTablet ? 26 : 22,
                        fontWeight: FontWeight.w900,
                        height: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        color: scoreColor.withOpacity(0.7),
                        size: 9,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'Nilai',
                        style: TextStyle(
                          color: MorotaiColors.textDim,
                          fontSize: isTablet ? 10 : 9,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  SHARED HELPER WIDGETS
  // ─────────────────────────────────────────────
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

  Widget _errorWidget(BuildContext context, String msg, VoidCallback onRetry) {
    final isTablet = _UBP.isTablet(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(_UBP.hPad(context)),
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 400,
              maxHeight: double.infinity,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isTablet ? 72 : 64,
                  height: isTablet ? 72 : 64,
                  decoration: BoxDecoration(
                    color: MorotaiColors.coral.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: MorotaiColors.coral.withOpacity(0.25),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.cloud_off_rounded,
                      color: MorotaiColors.coral,
                      size: isTablet ? 36 : 32,
                    ),
                  ),
                ),
                SizedBox(height: isTablet ? 18 : 14),
                Text(
                  'Ombak Menghalangi!',
                  style: TextStyle(
                    color: MorotaiColors.textWhite,
                    fontSize: isTablet ? 17 : 15,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text(
                    msg,
                    style: TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: isTablet ? 13.5 : 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: Icon(Icons.refresh_rounded, size: isTablet ? 16 : 15),
                    label: Text(
                      isTablet ? 'Coba Lagi' : 'Coba Lagi',
                      style: TextStyle(fontSize: isTablet ? 14 : 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MorotaiColors.lagoon,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 24 : 20,
                        vertical: isTablet ? 12 : 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyWidget(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final isTablet = _UBP.isTablet(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(_UBP.hPad(context)),
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: isTablet ? 84 : 72,
                  height: isTablet ? 84 : 72,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(color: iconColor.withOpacity(0.2)),
                  ),
                  child: Center(
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: isTablet ? 42 : 36,
                    ),
                  ),
                ),
                SizedBox(height: isTablet ? 18 : 14),
                Text(
                  title,
                  style: TextStyle(
                    color: MorotaiColors.textWhite,
                    fontSize: isTablet ? 18 : 16,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Text(
                    subtitle,
                    style: TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: isTablet ? 14 : 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
