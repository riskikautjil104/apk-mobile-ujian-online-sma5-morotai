import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';

class UjianHasilPage extends StatefulWidget {
  @override
  State<UjianHasilPage> createState() => _UjianHasilPageState();
}

class _UjianHasilPageState extends State<UjianHasilPage> {
  bool _loading = true;
  String? _error;

  Map<String, dynamic>? _ujianInfo;
  Map<String, dynamic>? _hasil;
  List<dynamic> _soal = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ujianInfo == null) {
      _ujianInfo =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _fetchData();
    }
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final token = await _getToken();
      final id = _ujianInfo!['id'];

      // Fetch detail ujian (untuk dapat soal)
      final resDetail = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      // Fetch hasil ujian (untuk nilai akhir dan jawaban siswa)
      final resHasil = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id/hasil'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final dataDetail = jsonDecode(resDetail.body);
      final dataHasil = jsonDecode(resHasil.body);

      print('=== DEBUG DETAIL ===');
      print(dataDetail);
      print('=== DEBUG HASIL ===');
      print(dataHasil);

      if (resDetail.statusCode == 200 && dataDetail['success'] == true) {
        final detail = dataDetail['data'];
        final questions = detail['questions'] ?? [];

        // Gabungkan data soal dengan jawaban siswa dari endpoint hasil
        List<dynamic> mergedQuestions = [];

        if (dataHasil['success'] == true && dataHasil['data'] != null) {
          final hasilData = dataHasil['data'];
          final jawabanList = hasilData['answers'] ?? []; // Asumsi struktur API

          for (var soal in questions) {
            final soalId = soal['id'];
            // Cari jawaban siswa untuk soal ini
            final jawabanSiswa = jawabanList.firstWhere(
              (j) => j['question_id'] == soalId,
              orElse: () => null,
            );

            if (jawabanSiswa != null) {
              // Tambahkan data jawaban ke soal
              soal['student_answer'] = jawabanSiswa['answer'];
              soal['student_sig'] = jawabanSiswa['sig']; // Field signature
              soal['is_correct'] = jawabanSiswa['is_correct'];
              soal['score'] = jawabanSiswa['score'];
            }

            mergedQuestions.add(soal);
          }
        }

        setState(() {
          _soal = mergedQuestions.isNotEmpty ? mergedQuestions : questions;
          _hasil = dataHasil['success'] == true ? dataHasil['data'] : {};
        });
      } else {
        setState(() {
          _soal = [];
          _hasil = dataHasil['success'] == true ? dataHasil['data'] : {};
        });
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  // Future<void> _fetchData() async {
  //   setState(() {
  //     _loading = true;
  //     _error = null;
  //   });

  //   try {
  //     final token = await _getToken();
  //     final id = _ujianInfo!['id'];

  //     // Fetch detail ujian (untuk dapat soal)
  //     final resDetail = await http.get(
  //       Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id'),
  //       headers: {'Authorization': 'Bearer $token'},
  //     );

  //     // Fetch hasil ujian (untuk nilai akhir)
  //     final resHasil = await http.get(
  //       Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$id/hasil'),
  //       headers: {'Authorization': 'Bearer $token'},
  //     );

  //     final dataDetail = jsonDecode(resDetail.body);
  //     final dataHasil = jsonDecode(resHasil.body);

  //     print('=== DEBUG DETAIL ===');
  //     print(dataDetail);
  //     print('=== DEBUG HASIL ===');
  //     print(dataHasil);

  //     if (resDetail.statusCode == 200 && dataDetail['success'] == true) {
  //       final detail = dataDetail['data'];
  //       final questions = detail['questions'] ?? [];

  //       setState(() {
  //         _soal = questions;
  //         _hasil = dataHasil['success'] == true ? dataHasil['data'] : {};
  //       });
  //     } else {
  //       // Kalau detail gagal, coba ambil hasil saja
  //       setState(() {
  //         _soal = [];
  //         _hasil = dataHasil['success'] == true ? dataHasil['data'] : {};
  //       });
  //     }
  //   } catch (e) {
  //     setState(() => _error = 'Error: $e');
  //   } finally {
  //     setState(() => _loading = false);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      appBar: _buildAppBar(),
      body: _loading
          ? _loadingWidget()
          : _error != null
          ? _errorWidget()
          : _buildContent(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final nama =
        _ujianInfo?['nama'] ??
        _ujianInfo?['exam_title'] ??
        _hasil?['exam_title'] ??
        'Hasil Ujian';
    return AppBar(
      backgroundColor: MorotaiColors.deep,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_rounded,
          color: MorotaiColors.textWhite,
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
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
            _ujianInfo?['mapel'] ??
                _ujianInfo?['subject'] ??
                _hasil?['subject'] ??
                '',
            style: const TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: MorotaiColors.shallows.withOpacity(0.25),
        ),
      ),
    );
  }

  Widget _buildContent() {
    // Kalau sama sekali tidak ada data
    if (_soal.isEmpty && _hasil == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MorotaiColors.coral.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MorotaiColors.coral.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚠️ Debug Info',
                    style: TextStyle(
                      color: MorotaiColors.coral,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'SoalKosong: ${_soal.isEmpty}',
                    style: const TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'Hasil: ${_hasil?.toString() ?? "null"}',
                    style: const TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('📭', style: TextStyle(fontSize: 48)),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada soal',
                    style: TextStyle(
                      color: MorotaiColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Cek apakah ada nilai atau belum
    final String? nilaiAkhir =
        _hasil?['nilai']?.toString() ?? _hasil?['score']?.toString();
    final bool adaNilai = nilaiAkhir != null;

    return Column(
      children: [
        // Header Nilai
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: adaNilai
                  ? [MorotaiColors.lagoon, MorotaiColors.sky]
                  : [MorotaiColors.sand.withOpacity(0.8), MorotaiColors.sand],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              Text(
                adaNilai ? nilaiAkhir! : '⏳',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: adaNilai ? 52 : 40,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                adaNilai ? 'Nilai Akhir' : 'Menunggu Penilaian',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (!adaNilai) ...[
                const SizedBox(height: 8),
                const Text(
                  'Hasil ujian belum diperiksa oleh guru',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statItem('Total', '${_soal.length}', MorotaiColors.sky),
                  _statItem(
                    'Tanggal',
                    _ujianInfo?['tanggal'] ?? _hasil?['tanggal'] ?? '-',
                    MorotaiColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Info ujian
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.quiz_outlined,
                color: MorotaiColors.textDim,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                '${_soal.length} soal',
                style: const TextStyle(
                  color: MorotaiColors.textDim,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                _ujianInfo?['mapel'] ?? _hasil?['subject'] ?? '',
                style: const TextStyle(
                  color: MorotaiColors.textDim,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),

        // List Soal
        Expanded(
          child: _soal.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada soal',
                    style: TextStyle(color: MorotaiColors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _soal.length,
                  itemBuilder: (ctx, i) => _buildSoalCard(_soal[i], i),
                ),
        ),
      ],
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildSoalCard(Map<String, dynamic> soal, int index) {
    final questionText = soal['question_text'] ?? '-';
    final questionType = soal['type'] ?? 'multiple_choice';

    // Data jawaban siswa
    final studentAnswer = soal['student_answer'];
    final studentSig = soal['student_sig']; // Field signature
    final isCorrect = soal['is_correct'];
    final questionScore = soal['score'];

    // Parse options - dari endpoint detail options dalam format JSON string
    List<String> optionsList = [];
    final optionsRaw = soal['options'];
    if (optionsRaw is String && optionsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(optionsRaw);
        if (decoded is Map) {
          optionsList = decoded.entries
              .map((e) => '${e.key}. ${e.value}')
              .toList();
        }
      } catch (_) {}
    } else if (optionsRaw is Map) {
      optionsList = optionsRaw.entries
          .map((e) => '${e.key}. ${e.value}')
          .toList();
    }

    final isEssay = questionType == 'essay';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: MorotaiColors.ocean,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MorotaiColors.shallows.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MorotaiColors.lagoon.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: MorotaiColors.lagoon,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    questionText,
                    style: const TextStyle(
                      color: MorotaiColors.textWhite,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Tampilkan skor jika ada
                if (questionScore != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: questionScore > 0
                          ? MorotaiColors.lagoon
                          : MorotaiColors.coral,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      questionScore.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
              ],
            ),
          ),

          // Options / Tipe soal
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tipe soal
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MorotaiColors.sky.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isEssay ? 'Essay' : 'Pilihan Ganda',
                    style: const TextStyle(
                      color: MorotaiColors.sky,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                // Jawaban siswa
                if (studentAnswer != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isCorrect == true
                          ? MorotaiColors.lagoon.withOpacity(0.15)
                          : isCorrect == false
                          ? MorotaiColors.coral.withOpacity(0.15)
                          : MorotaiColors.sand.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCorrect == true
                            ? MorotaiColors.lagoon
                            : isCorrect == false
                            ? MorotaiColors.coral
                            : MorotaiColors.sand,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Label jawaban
                        Row(
                          children: [
                            Icon(
                              isCorrect == true
                                  ? Icons.check_circle
                                  : isCorrect == false
                                  ? Icons.cancel
                                  : Icons.pending,
                              color: isCorrect == true
                                  ? MorotaiColors.lagoon
                                  : isCorrect == false
                                  ? MorotaiColors.coral
                                  : MorotaiColors.sand,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Jawaban Anda:',
                              style: TextStyle(
                                color: isCorrect == true
                                    ? MorotaiColors.lagoon
                                    : isCorrect == false
                                    ? MorotaiColors.coral
                                    : MorotaiColors.sand,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        // Isi jawaban
                        Text(
                          studentAnswer.toString(),
                          style: const TextStyle(
                            color: MorotaiColors.textWhite,
                            fontSize: 13,
                          ),
                        ),

                        // Tampilkan signature jika ada
                        if (studentSig != null && studentSig.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: MorotaiColors.deep.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.draw_rounded,
                                  color: MorotaiColors.sky,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Signature: $studentSig',
                                    style: const TextStyle(
                                      color: MorotaiColors.sky,
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                // Tampilkan options jika ada (hanya untuk pilihan ganda)
                if (!isEssay && optionsList.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Pilihan Jawaban:',
                    style: TextStyle(
                      color: MorotaiColors.textDim,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...optionsList.map(
                    (opt) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: MorotaiColors.shallows.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: MorotaiColors.shallows.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        opt,
                        style: const TextStyle(
                          color: MorotaiColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],

                // Kalau essay, tampilkan info
                if (isEssay && studentAnswer == null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MorotaiColors.sand.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: MorotaiColors.sand.withOpacity(0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.rate_review_outlined,
                          color: MorotaiColors.sand,
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Soal essay - perlu dinilai oleh guru',
                            style: TextStyle(
                              color: MorotaiColors.sand,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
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
  // Widget _buildSoalCard(Map<String, dynamic> soal, int index) {
  //   final questionText = soal['question_text'] ?? '-';
  //   final questionType = soal['type'] ?? 'multiple_choice';

  //   // Parse options - dari endpoint detail options dalam format JSON string
  //   List<String> optionsList = [];
  //   final optionsRaw = soal['options'];
  //   if (optionsRaw is String && optionsRaw.isNotEmpty) {
  //     try {
  //       final decoded = jsonDecode(optionsRaw);
  //       if (decoded is Map) {
  //         optionsList = decoded.entries
  //             .map((e) => '${e.key}. ${e.value}')
  //             .toList();
  //       }
  //     } catch (_) {}
  //   } else if (optionsRaw is Map) {
  //     optionsList = optionsRaw.entries
  //         .map((e) => '${e.key}. ${e.value}')
  //         .toList();
  //   }

  //   final isEssay = questionType == 'essay';

  //   return Container(
  //     margin: const EdgeInsets.only(bottom: 12),
  //     decoration: BoxDecoration(
  //       color: MorotaiColors.ocean,
  //       borderRadius: BorderRadius.circular(16),
  //       border: Border.all(color: MorotaiColors.shallows.withOpacity(0.3)),
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         // Header
  //         Container(
  //           padding: const EdgeInsets.all(12),
  //           decoration: BoxDecoration(
  //             color: MorotaiColors.lagoon.withOpacity(0.1),
  //             borderRadius: const BorderRadius.vertical(
  //               top: Radius.circular(16),
  //             ),
  //           ),
  //           child: Row(
  //             children: [
  //               Container(
  //                 width: 28,
  //                 height: 28,
  //                 decoration: BoxDecoration(
  //                   color: MorotaiColors.lagoon,
  //                   borderRadius: BorderRadius.circular(8),
  //                 ),
  //                 child: Center(
  //                   child: Text(
  //                     '${index + 1}',
  //                     style: const TextStyle(
  //                       color: Colors.white,
  //                       fontWeight: FontWeight.w700,
  //                       fontSize: 12,
  //                     ),
  //                   ),
  //                 ),
  //               ),
  //               const SizedBox(width: 10),
  //               Expanded(
  //                 child: Text(
  //                   questionText,
  //                   style: const TextStyle(
  //                     color: MorotaiColors.textWhite,
  //                     fontSize: 13,
  //                     fontWeight: FontWeight.w600,
  //                   ),
  //                   maxLines: 2,
  //                   overflow: TextOverflow.ellipsis,
  //                 ),
  //               ),
  //               const SizedBox(width: 8),
  //               Text('📝', style: const TextStyle(fontSize: 18)),
  //             ],
  //           ),
  //         ),

  //         // Options / Tipe soal
  //         Padding(
  //           padding: const EdgeInsets.all(12),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               // Tipe soal
  //               Container(
  //                 padding: const EdgeInsets.symmetric(
  //                   horizontal: 8,
  //                   vertical: 4,
  //                 ),
  //                 decoration: BoxDecoration(
  //                   color: MorotaiColors.sky.withOpacity(0.15),
  //                   borderRadius: BorderRadius.circular(6),
  //                 ),
  //                 child: Text(
  //                   isEssay ? 'Essay' : 'Pilihan Ganda',
  //                   style: const TextStyle(
  //                     color: MorotaiColors.sky,
  //                     fontSize: 10,
  //                     fontWeight: FontWeight.w600,
  //                   ),
  //                 ),
  //               ),

  //               // Tampilkan options jika ada (hanya untuk pilihan ganda)
  //               if (!isEssay && optionsList.isNotEmpty) ...[
  //                 const SizedBox(height: 10),
  //                 const Text(
  //                   'Pilihan Jawaban:',
  //                   style: TextStyle(
  //                     color: MorotaiColors.textDim,
  //                     fontSize: 11,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 6),
  //                 ...optionsList.map(
  //                   (opt) => Container(
  //                     margin: const EdgeInsets.only(bottom: 6),
  //                     padding: const EdgeInsets.symmetric(
  //                       horizontal: 10,
  //                       vertical: 8,
  //                     ),
  //                     decoration: BoxDecoration(
  //                       color: MorotaiColors.shallows.withOpacity(0.2),
  //                       borderRadius: BorderRadius.circular(8),
  //                       border: Border.all(
  //                         color: MorotaiColors.shallows.withOpacity(0.3),
  //                       ),
  //                     ),
  //                     child: Text(
  //                       opt,
  //                       style: const TextStyle(
  //                         color: MorotaiColors.textMuted,
  //                         fontSize: 12,
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //               ],

  //               // Kalau essay, tampilkan info
  //               if (isEssay) ...[
  //                 const SizedBox(height: 10),
  //                 Container(
  //                   padding: const EdgeInsets.all(10),
  //                   decoration: BoxDecoration(
  //                     color: MorotaiColors.sand.withOpacity(0.1),
  //                     borderRadius: BorderRadius.circular(8),
  //                     border: Border.all(
  //                       color: MorotaiColors.sand.withOpacity(0.3),
  //                     ),
  //                   ),
  //                   child: const Row(
  //                     children: [
  //                       Icon(
  //                         Icons.rate_review_outlined,
  //                         color: MorotaiColors.sand,
  //                         size: 16,
  //                       ),
  //                       SizedBox(width: 8),
  //                       Expanded(
  //                         child: Text(
  //                           'Soal essay - perlu dinilai oleh guru',
  //                           style: TextStyle(
  //                             color: MorotaiColors.sand,
  //                             fontSize: 12,
  //                           ),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ],
  //             ],
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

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
            'Memuat hasil ujian... 🌊',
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
              onPressed: _fetchData,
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
