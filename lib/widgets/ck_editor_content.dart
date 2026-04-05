import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import '../config/morotai_colors.dart';
import '../config/api_config.dart';

class CkEditorContent extends StatelessWidget {
  final String html;
  const CkEditorContent({super.key, required this.html});

  /// Pisahkan HTML menjadi segmen teks biasa dan LaTeX
  List<_Segment> _parseSegments(String input) {
    final segments = <_Segment>[];
    // Match $$...$$ (display) atau $...$ (inline)
    final regex = RegExp(r'\$\$(.+?)\$\$|\$(.+?)\$', dotAll: true);
    int last = 0;
    for (final m in regex.allMatches(input)) {
      if (m.start > last) {
        segments.add(_Segment(input.substring(last, m.start), false));
      }
      final formula = m.group(1) ?? m.group(2) ?? '';
      final isDisplay = m.group(1) != null;
      segments.add(_Segment(formula, true, isDisplay: isDisplay));
      last = m.end;
    }
    if (last < input.length) {
      segments.add(_Segment(input.substring(last), false));
    }
    return segments;
  }

  @override
  Widget build(BuildContext context) {
    final segments = _parseSegments(html);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: segments.map((seg) {
        if (seg.isMath) {
          return Padding(
            padding: EdgeInsets.symmetric(
              vertical: seg.isDisplay ? 8 : 2,
            ),
            child: Math.tex(
              seg.content,
              mathStyle: seg.isDisplay ? MathStyle.display : MathStyle.text,
              textStyle: const TextStyle(
                color: MorotaiColors.textWhite,
                fontSize: 14,
              ),
              onErrorFallback: (e) => Text(
                seg.content,
                style: const TextStyle(
                  color: MorotaiColors.sand,
                  fontSize: 13,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          );
        }

        // Render HTML biasa
        return Html(
          data: seg.content,
          style: {
            'body': Style(
              color: MorotaiColors.textWhite,
              fontSize: FontSize(13),
              margin: Margins.zero,
              padding: HtmlPaddings.zero,
            ),
            'p': Style(
              color: MorotaiColors.textWhite,
              fontSize: FontSize(13),
              margin: Margins.only(bottom: 4),
            ),
            'strong': Style(
              color: MorotaiColors.textWhite,
              fontWeight: FontWeight.w700,
            ),
            'em': Style(
              color: MorotaiColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
            'ul': Style(color: MorotaiColors.textWhite),
            'ol': Style(color: MorotaiColors.textWhite),
            'li': Style(color: MorotaiColors.textWhite, fontSize: FontSize(13)),
            'table': Style(
              border: Border.all(color: MorotaiColors.shallows.withOpacity(0.3)),
            ),
            'td': Style(
              color: MorotaiColors.textWhite,
              padding: HtmlPaddings.all(6),
              border: Border.all(color: MorotaiColors.shallows.withOpacity(0.2)),
            ),
            'th': Style(
              color: MorotaiColors.sky,
              fontWeight: FontWeight.w700,
              padding: HtmlPaddings.all(6),
              backgroundColor: MorotaiColors.lagoon.withOpacity(0.2),
            ),
            // Arabic RTL support
            '[dir="rtl"]': Style(
              direction: TextDirection.rtl,
              textAlign: TextAlign.right,
              fontFamily: 'Amiri',
            ),
          },
          extensions: [
            TagExtension(
              tagsToExtend: {'img'},
              builder: (context) {
                // Fix URL gambar dari /storage/... jadi full URL
                var src = context.attributes['src'] ?? '';
                if (src.startsWith('/storage')) {
                  src = '${ApiConfig.baseUrl}$src';
                } else if (src.startsWith('http')) {
                  // sudah full URL, biarkan
                } else {
                  src = '${ApiConfig.baseUrl}/$src';
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      src,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MorotaiColors.shallows.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.broken_image_outlined,
                                color: MorotaiColors.textDim, size: 16),
                            SizedBox(width: 6),
                            Text('Gambar tidak tersedia',
                                style: TextStyle(
                                    color: MorotaiColors.textDim, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      }).toList(),
    );
  }
}

class _Segment {
  final String content;
  final bool isMath;
  final bool isDisplay;
  const _Segment(this.content, this.isMath, {this.isDisplay = false});
}