import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:convert';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';
import '../widgets/ck_editor_content.dart';

class UjianHasilPage extends StatefulWidget {
  const UjianHasilPage({super.key});

  @override
  State<UjianHasilPage> createState() => _UjianHasilPageState();
}

class _UjianHasilPageState extends State<UjianHasilPage> {
  bool _loading = true;
  bool _loadingPrint = false;
  String? _error;

  Map<String, dynamic>? _ujianInfo;
  Map<String, dynamic>? _siswa;
  Map<String, dynamic>? _ujianDetail;
  Map<String, dynamic>? _ringkasan;
  List<dynamic> _soal = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ujianInfo == null) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ??
          {};
      _ujianInfo = args;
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
      final examId = _ujianInfo?['exam_id'] ?? _ujianInfo?['id'] ?? 0;
      if (examId == 0) {
        setState(() {
          _error = 'ID ujian tidak valid';
          _loading = false;
        });
        return;
      }
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$examId/cetak'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        final d = data['data'];
        setState(() {
          _siswa = d['siswa'];
          _ujianDetail = d['ujian'];
          _ringkasan = d['ringkasan'];
          _soal = d['soal'] ?? [];
        });
      } else {
        setState(() => _error = data['message'] ?? 'Gagal memuat hasil ujian');
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  // ── GENERATE & PRINT PDF ──
  // Future<void> _cetakHasil() async {
  //   setState(() => _loadingPrint = true);
  //   try {
  //     final doc = pw.Document();
  //     final font = await PdfGoogleFonts.nunitoRegular();
  //     final fontBold = await PdfGoogleFonts.nunitoBold();
  //     final fontBlack = await PdfGoogleFonts.nunitoExtraBold();

  //     final nilai = _ringkasan?['nilai_total'];
  //     final benar = _ringkasan?['jawaban_benar'] ?? 0;
  //     final salah = _ringkasan?['jawaban_salah'] ?? 0;
  //     final totalPg = _ringkasan?['total_soal_pg'] ?? 0;
  //     final totalEssay = _ringkasan?['total_soal_essay'] ?? 0;
  //     final namaSiswa = _siswa?['nama'] ?? '-';
  //     final nis = _siswa?['nis'] ?? '-';
  //     final kelas = _siswa?['kelas'] ?? '-';
  //     final namaUjian = _ujianDetail?['nama'] ?? '-';
  //     final mapel = _ujianDetail?['mapel'] ?? '-';
  //     final tanggal = _ujianDetail?['tanggal'] ?? '-';

  //     // Warna tema
  //     final colorPrimary = PdfColor.fromHex('#0077B6');
  //     final colorSuccess = PdfColor.fromHex('#2D9B5A');
  //     final colorDanger = PdfColor.fromHex('#E05252');
  //     final colorWarning = PdfColor.fromHex('#E0A050');
  //     final colorBg = PdfColor.fromHex('#F0F6FF');
  //     final colorHeaderBg = PdfColor.fromHex('#0077B6');
  //     final colorWhite = PdfColors.white;
  //     final colorText = PdfColor.fromHex('#1A2B3C');
  //     final colorMuted = PdfColor.fromHex('#6B7C93');
  //     final colorBorder = PdfColor.fromHex('#C8D8EA');

  //     // Pisahkan soal PG dan Essay
  //     final soalPg = _soal
  //         .where((s) => (s['tipe'] ?? 'pg') != 'essay')
  //         .toList();
  //     final soalEssay = _soal
  //         .where((s) => (s['tipe'] ?? '') == 'essay')
  //         .toList();

  //     doc.addPage(
  //       pw.MultiPage(
  //         pageFormat: PdfPageFormat.a4,
  //         margin: const pw.EdgeInsets.all(32),
  //         header: (ctx) => _buildPdfHeader(
  //           font: font,
  //           fontBold: fontBold,
  //           fontBlack: fontBlack,
  //           namaUjian: namaUjian,
  //           mapel: mapel,
  //           tanggal: tanggal,
  //           namaSiswa: namaSiswa,
  //           nis: nis,
  //           kelas: kelas,
  //           nilai: nilai,
  //           benar: benar,
  //           salah: salah,
  //           totalPg: totalPg,
  //           totalEssay: totalEssay,
  //           colorPrimary: colorPrimary,
  //           colorSuccess: colorSuccess,
  //           colorDanger: colorDanger,
  //           colorWarning: colorWarning,
  //           colorBg: colorBg,
  //           colorHeaderBg: colorHeaderBg,
  //           colorWhite: colorWhite,
  //           colorText: colorText,
  //           colorMuted: colorMuted,
  //           colorBorder: colorBorder,
  //         ),
  //         build: (ctx) => [
  //           // ── Soal PG ──
  //           if (soalPg.isNotEmpty) ...[
  //             pw.SizedBox(height: 16),
  //             _sectionTitle('Bagian A — Pilihan Ganda', colorPrimary, fontBold),
  //             pw.SizedBox(height: 8),
  //             ...soalPg.asMap().entries.map(
  //               (e) => _buildPdfSoalPg(
  //                 e.key,
  //                 e.value,
  //                 font: font,
  //                 fontBold: fontBold,
  //                 colorSuccess: colorSuccess,
  //                 colorDanger: colorDanger,
  //                 colorBg: colorBg,
  //                 colorText: colorText,
  //                 colorMuted: colorMuted,
  //                 colorBorder: colorBorder,
  //                 colorWhite: colorWhite,
  //               ),
  //             ),
  //           ],

  //           // ── Soal Essay ──
  //           if (soalEssay.isNotEmpty) ...[
  //             pw.SizedBox(height: 16),
  //             _sectionTitle('Bagian B — Essay', colorWarning, fontBold),
  //             pw.SizedBox(height: 8),
  //             ...soalEssay.asMap().entries.map(
  //               (e) => _buildPdfSoalEssay(
  //                 e.key,
  //                 e.value,
  //                 font: font,
  //                 fontBold: fontBold,
  //                 colorWarning: colorWarning,
  //                 colorBg: colorBg,
  //                 colorText: colorText,
  //                 colorMuted: colorMuted,
  //                 colorBorder: colorBorder,
  //                 colorWhite: colorWhite,
  //               ),
  //             ),
  //           ],

  //           // ── Footer ──
  //           pw.SizedBox(height: 24),
  //           pw.Divider(color: colorBorder),
  //           pw.SizedBox(height: 6),
  //           pw.Text(
  //             'Dicetak otomatis oleh SIMORO SMANLI • ${DateTime.now().day}-${DateTime.now().month}-${DateTime.now().year}',
  //             style: pw.TextStyle(font: font, fontSize: 8, color: colorMuted),
  //             textAlign: pw.TextAlign.center,
  //           ),
  //         ],
  //       ),
  //     );

  //     await Printing.layoutPdf(
  //       onLayout: (format) async => doc.save(),
  //       name: 'Hasil Ujian - $namaUjian',
  //     );
  //   } catch (e) {
  //     _showSnack('Gagal generate PDF: $e');
  //   } finally {
  //     setState(() => _loadingPrint = false);
  //   }
  // }
  Future<void> _cetakHasil() async {
  setState(() => _loadingPrint = true);
  try {
    final token = await _getToken();
    final examId = _ujianInfo?['exam_id'] ?? _ujianInfo?['id'];
    if (examId == null) {
      _showSnack('ID ujian tidak ditemukan');
      return;
    }

    // Minta signed URL dari API
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/siswa/ujian/$examId/cetak-url'),
      headers: {'Authorization': 'Bearer $token'},
    );

    final data = jsonDecode(res.body);
    if (data['success'] == true) {
      final pdfUrl = data['url'] as String;
      if (!mounted) return;
      // Buka WebView in-app
      Navigator.pushNamed(context, '/ujian-cetak', arguments: pdfUrl);
    } else {
      _showSnack(data['message'] ?? 'Gagal mendapatkan URL cetak');
    }
  } catch (e) {
    _showSnack('Error: $e');
  } finally {
    setState(() => _loadingPrint = false);
  }
}

  // ── PDF Header (muncul di setiap halaman) ──
  pw.Widget _buildPdfHeader({
    required pw.Font font,
    required pw.Font fontBold,
    required pw.Font fontBlack,
    required String namaUjian,
    required String mapel,
    required String tanggal,
    required String namaSiswa,
    required String nis,
    required String kelas,
    required dynamic nilai,
    required dynamic benar,
    required dynamic salah,
    required dynamic totalPg,
    required dynamic totalEssay,
    required PdfColor colorPrimary,
    required PdfColor colorSuccess,
    required PdfColor colorDanger,
    required PdfColor colorWarning,
    required PdfColor colorBg,
    required PdfColor colorHeaderBg,
    required PdfColor colorWhite,
    required PdfColor colorText,
    required PdfColor colorMuted,
    required PdfColor colorBorder,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header sekolah
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pw.BoxDecoration(
            color: colorHeaderBg,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SMA Negeri 5 Kab Pulau Morotai',
                    style: pw.TextStyle(
                      font: fontBlack,
                      fontSize: 13,
                      color: colorWhite,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'SIMORO SMANLI — Sistem Informasi Ujian Online',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      color: colorWhite,
                    ),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: pw.BoxDecoration(
                  color: colorWhite,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'LEMBAR HASIL UJIAN',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 9,
                    color: colorWhite,
                  ),
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 10),

        // Info siswa + ujian
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Identitas siswa
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: colorBg,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: colorBorder),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Identitas Siswa',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 9,
                        color: colorPrimary,
                      ),
                    ),
                    pw.Divider(color: colorBorder, height: 8),
                    _infoRow(
                      'Nama',
                      namaSiswa,
                      font,
                      fontBold,
                      colorText,
                      colorMuted,
                    ),
                    _infoRow('NIS', nis, font, fontBold, colorText, colorMuted),
                    _infoRow(
                      'Kelas',
                      kelas,
                      font,
                      fontBold,
                      colorText,
                      colorMuted,
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 10),
            // Identitas ujian
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: colorBg,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: colorBorder),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Detail Ujian',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 9,
                        color: colorPrimary,
                      ),
                    ),
                    pw.Divider(color: colorBorder, height: 8),
                    _infoRow(
                      'Ujian',
                      namaUjian,
                      font,
                      fontBold,
                      colorText,
                      colorMuted,
                    ),
                    _infoRow(
                      'Mapel',
                      mapel,
                      font,
                      fontBold,
                      colorText,
                      colorMuted,
                    ),
                    _infoRow(
                      'Tanggal',
                      tanggal,
                      font,
                      fontBold,
                      colorText,
                      colorMuted,
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 10),
            // Nilai
            pw.Container(
              width: 100,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: nilai != null ? colorSuccess : colorWarning,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    nilai != null ? '$nilai' : '?',
                    style: pw.TextStyle(
                      font: fontBlack,
                      fontSize: 32,
                      color: colorWhite,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.Text(
                    nilai != null ? 'Nilai Akhir' : 'Belum Dinilai',
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 8,
                      color: colorWhite,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 6),
                  pw.Divider(color: colorWhite),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                    children: [
                      pw.Column(
                        children: [
                          pw.Text(
                            '$benar',
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 11,
                              color: colorWhite,
                            ),
                          ),
                          pw.Text(
                            'Benar',
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 7,
                              color: colorWhite,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        children: [
                          pw.Text(
                            '$salah',
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 11,
                              color: colorWhite,
                            ),
                          ),
                          pw.Text(
                            'Salah',
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 7,
                              color: colorWhite,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
      ],
    );
  }

  pw.Widget _infoRow(
    String label,
    String value,
    pw.Font font,
    pw.Font fontBold,
    PdfColor colorText,
    PdfColor colorMuted,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 55,
            child: pw.Text(
              label,
              style: pw.TextStyle(font: font, fontSize: 8, color: colorMuted),
            ),
          ),
          pw.Text(
            ': ',
            style: pw.TextStyle(font: font, fontSize: 8, color: colorMuted),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: fontBold,
                fontSize: 8,
                color: colorText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title, PdfColor color, pw.Font fontBold) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border(left: pw.BorderSide(color: color, width: 4)),
        color: color,
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(font: fontBold, fontSize: 10, color: color),
      ),
    );
  }

  pw.Widget _buildPdfSoalPg(
    int index,
    Map<String, dynamic> soal, {
    required pw.Font font,
    required pw.Font fontBold,
    required PdfColor colorSuccess,
    required PdfColor colorDanger,
    required PdfColor colorBg,
    required PdfColor colorText,
    required PdfColor colorMuted,
    required PdfColor colorBorder,
    required PdfColor colorWhite,
  }) {
    final isCorrect = soal['is_correct'] == true;
    final jawabanSiswa = soal['jawaban_siswa']?.toString().toUpperCase() ?? '-';
    final jawabanBenar = soal['jawaban_benar']?.toString().toUpperCase() ?? '-';
    final nilaiPg = soal['nilai_pg'];

    // Strip HTML tags untuk PDF
    String stripHtml(String? html) {
      if (html == null) return '-';
      return html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    }

    final statusColor = isCorrect ? colorSuccess : colorDanger;
    final statusLabel = isCorrect ? 'BENAR' : 'SALAH';

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(
          color: isCorrect ? colorSuccess : colorDanger,
          width: 0.8,
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Header soal
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: statusColor,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(6),
                topRight: pw.Radius.circular(6),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 20,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    color: statusColor,
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: statusColor, width: 0.5),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      '${soal['nomor'] ?? index + 1}',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 8,
                        color: statusColor,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    stripHtml(soal['pertanyaan']),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      color: colorText,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: pw.BoxDecoration(
                    color: statusColor,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    statusLabel,
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 8,
                      color: colorWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Opsi + jawaban
          pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              children: [
                // Opsi A-D
                pw.Row(
                  children: ['a', 'b', 'c', 'd'].map((h) {
                    final opsi = soal['opsi_$h'];
                    if (opsi == null) return pw.SizedBox();
                    final key = h.toUpperCase();
                    final isBenar = key == jawabanBenar;
                    final isSiswa = key == jawabanSiswa;
                    PdfColor bg = colorBg;
                    PdfColor textC = colorMuted;
                    if (isBenar) {
                      bg = colorSuccess;
                      textC = colorSuccess;
                    }
                    if (isSiswa && !isBenar) {
                      bg = colorDanger;
                      textC = colorDanger;
                    }
                    return pw.Expanded(
                      child: pw.Container(
                        margin: const pw.EdgeInsets.only(right: 4),
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: bg,
                          borderRadius: pw.BorderRadius.circular(4),
                          border: pw.Border.all(
                            color: isBenar
                                ? colorSuccess
                                : isSiswa
                                ? colorDanger
                                : colorBorder,
                            width: 0.5,
                          ),
                        ),
                        child: pw.Text(
                          '$key. ${stripHtml(opsi.toString())}',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 8,
                            color: textC,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                pw.SizedBox(height: 6),
                // Jawaban summary
                pw.Row(
                  children: [
                    pw.Text(
                      'Jawaban kamu: ',
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 8,
                        color: colorMuted,
                      ),
                    ),
                    pw.Text(
                      jawabanSiswa,
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 8,
                        color: isCorrect ? colorSuccess : colorDanger,
                      ),
                    ),
                    pw.Text(
                      '   •   Kunci: ',
                      style: pw.TextStyle(
                        font: font,
                        fontSize: 8,
                        color: colorMuted,
                      ),
                    ),
                    pw.Text(
                      jawabanBenar,
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 8,
                        color: colorSuccess,
                      ),
                    ),
                    if (nilaiPg != null) ...[
                      pw.Text(
                        '   •   Poin: ',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 8,
                          color: colorMuted,
                        ),
                      ),
                      pw.Text(
                        '+$nilaiPg',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 8,
                          color: colorSuccess,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPdfSoalEssay(
    int index,
    Map<String, dynamic> soal, {
    required pw.Font font,
    required pw.Font fontBold,
    required PdfColor colorWarning,
    required PdfColor colorBg,
    required PdfColor colorText,
    required PdfColor colorMuted,
    required PdfColor colorBorder,
    required PdfColor colorWhite,
  }) {
    final jawabanSiswa = soal['jawaban_siswa']?.toString() ?? '(tidak dijawab)';
    final nilaiEssay = soal['nilai_essay'];

    String stripHtml(String? html) {
      if (html == null) return '-';
      return html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    }

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: colorWarning, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: colorWarning,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(6),
                topRight: pw.Radius.circular(6),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 20,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    color: colorWarning,
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: colorWarning, width: 0.5),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      '${soal['nomor'] ?? index + 1}',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 8,
                        color: colorWarning,
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    stripHtml(soal['pertanyaan']),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      color: colorText,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: pw.BoxDecoration(
                    color: nilaiEssay != null ? colorWarning : colorMuted,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    nilaiEssay != null ? 'Nilai: $nilaiEssay' : 'Belum Dinilai',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 8,
                      color: colorWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Jawaban:',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 8,
                    color: colorMuted,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: colorBg,
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: colorBorder, width: 0.5),
                  ),
                  child: pw.Text(
                    stripHtml(jawabanSiswa),
                    style: pw.TextStyle(
                      font: font,
                      fontSize: 9,
                      color: colorText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: MorotaiColors.lagoon.withOpacity(0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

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
    final nama = _ujianDetail?['nama'] ?? _ujianInfo?['nama'] ?? 'Hasil Ujian';
    final mapel = _ujianDetail?['mapel'] ?? _ujianInfo?['mapel'] ?? '';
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
            mapel,
            style: const TextStyle(
              color: MorotaiColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      actions: [
        if (!_loading && _error == null)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: _loadingPrint
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MorotaiColors.sky,
                      ),
                    ),
                  )
                : TextButton.icon(
                    onPressed: _cetakHasil,
                    icon: const Icon(
                      Icons.print_rounded,
                      color: MorotaiColors.sky,
                      size: 18,
                    ),
                    label: const Text(
                      'Cetak',
                      style: TextStyle(
                        color: MorotaiColors.sky,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: MorotaiColors.sky.withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: MorotaiColors.sky.withOpacity(0.3),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                  ),
          ),
      ],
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
    final nilai = _ringkasan?['nilai_total'];
    final benar = _ringkasan?['jawaban_benar'] ?? 0;
    final salah = _ringkasan?['jawaban_salah'] ?? 0;
    final totalPg = _ringkasan?['total_soal_pg'] ?? 0;
    final totalEssay = _ringkasan?['total_soal_essay'] ?? 0;
    final statusPenilaian = _ringkasan?['status_penilaian'] ?? '';
    final sudahDinilai = statusPenilaian == 'Sudah Dinilai';

    return Column(
      children: [
        // ── Header Nilai ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: sudahDinilai
                  ? [MorotaiColors.lagoon, MorotaiColors.sky]
                  : [const Color(0xFF8B6914), MorotaiColors.sand],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              Text(
                nilai != null ? '$nilai' : '?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: nilai != null ? 56 : 44,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                sudahDinilai ? 'Nilai Akhir' : 'Menunggu Penilaian',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              // Stats row — pakai Icon bukan emoji
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statItem(
                    Icons.check_circle_rounded,
                    'Benar',
                    '$benar',
                    const Color(0xFF4DD08A),
                  ),
                  _divider(),
                  _statItem(
                    Icons.cancel_rounded,
                    'Salah',
                    '$salah',
                    const Color(0xFFFF6B6B),
                  ),
                  _divider(),
                  _statItem(
                    Icons.radio_button_checked_rounded,
                    'PG',
                    '$totalPg',
                    Colors.white70,
                  ),
                  _divider(),
                  _statItem(
                    Icons.edit_note_rounded,
                    'Essay',
                    '$totalEssay',
                    Colors.white70,
                  ),
                ],
              ),
              if (_siswa != null) ...[
                const SizedBox(height: 12),
                Text(
                  '${_siswa!['nama']} • ${_siswa!['nis']} • ${_siswa!['kelas']}',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _soal.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada soal',
                    style: TextStyle(color: MorotaiColors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _soal.length,
                  itemBuilder: (ctx, i) => _buildSoalCard(_soal[i], i),
                ),
        ),
      ],
    );
  }

  // ── Stats item pakai Icon ──
  Widget _statItem(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 10),
        ),
      ],
    );
  }

  Widget _divider() =>
      Container(height: 36, width: 1, color: Colors.white.withOpacity(0.2));

  Widget _buildSoalCard(Map<String, dynamic> soal, int index) {
    final tipe = soal['tipe'] ?? 'pg';
    final isEssay = tipe == 'essay';
    final isCorrect = soal['is_correct'];
    final pertanyaan = soal['pertanyaan'] ?? '-';
    final jawabanSiswa = soal['jawaban_siswa'];
    final jawabanBenar = soal['jawaban_benar'];
    final status = soal['status'] ?? '';
    final nilaiPg = soal['nilai_pg'];
    final nilaiEssay = soal['nilai_essay'];

    Color borderColor;
    Color headerBg;
    IconData statusIcon;
    if (isEssay) {
      borderColor = MorotaiColors.sand.withOpacity(0.5);
      headerBg = MorotaiColors.sand.withOpacity(0.08);
      statusIcon = Icons.rate_review_outlined;
    } else if (isCorrect == true) {
      borderColor = MorotaiColors.palm.withOpacity(0.5);
      headerBg = MorotaiColors.palm.withOpacity(0.08);
      statusIcon = Icons.check_circle_rounded;
    } else {
      borderColor = MorotaiColors.coral.withOpacity(0.5);
      headerBg = MorotaiColors.coral.withOpacity(0.08);
      statusIcon = Icons.cancel_rounded;
    }

    Color statusColor = isEssay
        ? MorotaiColors.sand
        : isCorrect == true
        ? MorotaiColors.palm
        : MorotaiColors.coral;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: MorotaiColors.ocean,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: headerBg,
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
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withOpacity(0.4)),
                  ),
                  child: Center(
                    child: Text(
                      '${soal['nomor'] ?? index + 1}',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: MorotaiColors.sky.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isEssay
                            ? Icons.edit_note_rounded
                            : Icons.radio_button_checked_rounded,
                        color: MorotaiColors.sky,
                        size: 11,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isEssay ? 'Essay' : 'PG',
                        style: const TextStyle(
                          color: MorotaiColors.sky,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Icon(statusIcon, color: statusColor, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      isEssay
                          ? (nilaiEssay != null ? 'Nilai: $nilaiEssay' : status)
                          : (nilaiPg != null ? '+$nilaiPg' : status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CkEditorContent(html: pertanyaan),
                const SizedBox(height: 12),
                if (!isEssay) ...[
                  ...['a', 'b', 'c', 'd'].map((huruf) {
                    final opsi = soal['opsi_$huruf'];
                    if (opsi == null) return const SizedBox.shrink();
                    final key = huruf.toUpperCase();
                    final isJawabanSiswa =
                        jawabanSiswa?.toString().toUpperCase() == key;
                    final isJawabanBenar =
                        jawabanBenar?.toString().toUpperCase() == key;

                    Color opsiColor = MorotaiColors.shallows.withOpacity(0.15);
                    Color textColor = MorotaiColors.textMuted;
                    Widget? trailingIcon;

                    if (isJawabanBenar) {
                      opsiColor = MorotaiColors.palm.withOpacity(0.2);
                      textColor = MorotaiColors.palm;
                      trailingIcon = const Icon(
                        Icons.check_circle_rounded,
                        color: MorotaiColors.palm,
                        size: 16,
                      );
                    }
                    if (isJawabanSiswa && !isJawabanBenar) {
                      opsiColor = MorotaiColors.coral.withOpacity(0.2);
                      textColor = MorotaiColors.coral;
                      trailingIcon = const Icon(
                        Icons.cancel_rounded,
                        color: MorotaiColors.coral,
                        size: 16,
                      );
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: opsiColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isJawabanBenar
                              ? MorotaiColors.palm.withOpacity(0.4)
                              : isJawabanSiswa
                              ? MorotaiColors.coral.withOpacity(0.4)
                              : MorotaiColors.shallows.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$key. ',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          Expanded(
                            child: CkEditorContent(html: opsi.toString()),
                          ),
                          if (trailingIcon != null) trailingIcon,
                        ],
                      ),
                    );
                  }),
                  if (jawabanSiswa != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_rounded,
                          color: MorotaiColors.textDim,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Jawaban kamu: ',
                          style: TextStyle(
                            color: MorotaiColors.textDim,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          jawabanSiswa.toString().toUpperCase(),
                          style: TextStyle(
                            color: isCorrect == true
                                ? MorotaiColors.palm
                                : MorotaiColors.coral,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          '  •  ',
                          style: TextStyle(
                            color: MorotaiColors.textDim,
                            fontSize: 11,
                          ),
                        ),
                        const Icon(
                          Icons.vpn_key_rounded,
                          color: MorotaiColors.textDim,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Kunci: ',
                          style: TextStyle(
                            color: MorotaiColors.textDim,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          jawabanBenar?.toString().toUpperCase() ?? '-',
                          style: const TextStyle(
                            color: MorotaiColors.palm,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ] else ...[
                  const Row(
                    children: [
                      Icon(
                        Icons.rate_review_outlined,
                        color: MorotaiColors.textDim,
                        size: 12,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Jawaban kamu:',
                        style: TextStyle(
                          color: MorotaiColors.textDim,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MorotaiColors.sand.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: MorotaiColors.sand.withOpacity(0.25),
                      ),
                    ),
                    child: CkEditorContent(
                      html: jawabanSiswa?.toString() ?? '(tidak dijawab)',
                    ),
                  ),
                  if (nilaiEssay != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: MorotaiColors.sand,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Nilai essay: $nilaiEssay',
                          style: const TextStyle(
                            color: MorotaiColors.sand,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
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
            const Icon(
              Icons.cloud_off_rounded,
              color: MorotaiColors.textMuted,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Terjadi kesalahan',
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
