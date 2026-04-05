import 'package:flutter/material.dart';
import '../config/morotai_colors.dart';

class LicensePage extends StatelessWidget {
  const LicensePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Lisensi APK'),
        backgroundColor: MorotaiColors.lagoon,
        foregroundColor: MorotaiColors.textWhite,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Simoro Morotai - SMA Negeri 5 Kab. Pulau Morotai',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: MorotaiColors.lagoon,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Versi: Ake Malako Beta (Tahap Uji Coba)',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              'Hak milik dan pengelolaan aplikasi ini sepenuhnya dimiliki oleh SMA Negeri 5 Kab. Pulau Morotai. Dilarang memperbanyak, memodifikasi, atau mendistribusikan tanpa izin resmi.',
              style: TextStyle(fontSize: 14, color: MorotaiColors.textDark),
            ),
            SizedBox(height: 32),
            Text(
              '© 2026 SMA Negeri 5 Kab. Pulau Morotai',
              style: TextStyle(fontSize: 14, color: MorotaiColors.textDim),
            ),
          ],
        ),
      ),
    );
  }
}
