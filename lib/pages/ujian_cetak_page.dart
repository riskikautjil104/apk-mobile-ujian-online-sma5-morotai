// lib/pages/ujian_cetak_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../config/morotai_colors.dart';

class UjianCetakPage extends StatefulWidget {
  const UjianCetakPage({super.key});

  @override
  State<UjianCetakPage> createState() => _UjianCetakPageState();
}

class _UjianCetakPageState extends State<UjianCetakPage> {
  InAppWebViewController? _webController;
  bool _loading = true;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    final url = ModalRoute.of(context)?.settings.arguments as String? ?? '';

    return Scaffold(
      backgroundColor: MorotaiColors.abyssal,
      appBar: AppBar(
        backgroundColor: MorotaiColors.deep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: MorotaiColors.textWhite),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pratinjau Hasil Ujian',
          style: TextStyle(color: MorotaiColors.textWhite, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded, color: MorotaiColors.sky),
            tooltip: 'Print / Simpan PDF',
            onPressed: () async {
              await _webController?.printCurrentPage();
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded, color: MorotaiColors.sky),
            tooltip: 'Bagikan',
            onPressed: () async {
              await _webController?.evaluateJavascript(source: 'window.print()');
            },
          ),
          const SizedBox(width: 6),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _loading
              ? LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: MorotaiColors.shallows.withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(MorotaiColors.sky),
                  minHeight: 3,
                )
              : const SizedBox(height: 3),
        ),
      ),
      body: url.isEmpty
          ? const Center(
              child: Text('URL tidak valid', style: TextStyle(color: MorotaiColors.textMuted)),
            )
          : InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(url)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                iframeAllow: 'camera; microphone',
                iframeAllowFullscreen: true,
                supportZoom: true,
                useWideViewPort: true,
                loadWithOverviewMode: true,
              ),
              onWebViewCreated: (controller) {
                _webController = controller;
              },
              onLoadStart: (controller, url) {
                setState(() => _loading = true);
              },
              onProgressChanged: (controller, progress) {
                setState(() => _progress = progress / 100);
              },
              onLoadStop: (controller, url) {
                setState(() => _loading = false);
              },
              onReceivedError: (controller, request, error) {
                setState(() => _loading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal memuat: ${error.description}'),
                    backgroundColor: MorotaiColors.coral,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
            ),
    );
  }
}