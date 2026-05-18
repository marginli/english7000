import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/vocab_provider.dart';
import '../utils/app_themes.dart';
import '../providers/settings_provider.dart';

class ShareCardScreen extends ConsumerStatefulWidget {
  const ShareCardScreen({super.key});

  @override
  ConsumerState<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends ConsumerState<ShareCardScreen> {
  final _repaintKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _share() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/vocab_progress.png');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'English 7000 學習進度分享',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('分享失敗：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(statsProvider);
    final streak = ref.watch(streakProvider);
    final settings = ref.watch(settingsProvider);
    final total = stats.unseen + stats.learning + stats.mastered;

    final now = DateTime.now();
    final dateStr =
        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';

    final primaryColor = switch (settings.scheme) {
      AppColorScheme.blue => const Color(0xFF4A90E2),
      AppColorScheme.green => const Color(0xFF2E7D32),
      AppColorScheme.purple => const Color(0xFF6A1B9A),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('分享進度卡片')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // The share card
            Center(
              child: RepaintBoundary(
                key: _repaintKey,
                child: _ShareCard(
                  stats: stats,
                  streak: streak.streak,
                  dateStr: dateStr,
                  total: total,
                  primaryColor: primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              icon: _isSharing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.share),
              label: const Text('分享進度'),
              onPressed: _isSharing ? null : _share,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareCard extends StatelessWidget {
  final ({int unseen, int learning, int mastered}) stats;
  final int streak;
  final String dateStr;
  final int total;
  final Color primaryColor;

  const _ShareCard({
    required this.stats,
    required this.streak,
    required this.dateStr,
    required this.total,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 320,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, primaryColor.withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App name
            Row(
              children: [
                const Icon(Icons.book, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'English 7000',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Mastered count — big number
            Text(
              '${stats.mastered}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 64,
                fontWeight: FontWeight.bold,
                height: 1.0,
              ),
            ),
            const Text(
              '個單字已熟練',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            // Mini pie chart
            if (total > 0)
              SizedBox(
                height: 80,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 1,
                    centerSpaceRadius: 20,
                    sections: [
                      if (stats.mastered > 0)
                        PieChartSectionData(
                          value: stats.mastered.toDouble(),
                          color: Colors.white,
                          title: '',
                          radius: 30,
                        ),
                      if (stats.learning > 0)
                        PieChartSectionData(
                          value: stats.learning.toDouble(),
                          color: Colors.white54,
                          title: '',
                          radius: 30,
                        ),
                      if (stats.unseen > 0)
                        PieChartSectionData(
                          value: stats.unseen.toDouble(),
                          color: Colors.white24,
                          title: '',
                          radius: 30,
                        ),
                    ],
                  ),
                ),
              ),
            const Spacer(),
            // Bottom row: streak + date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_fire_department,
                        color: Colors.orangeAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '連續 $streak 天',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
                Text(
                  dateStr,
                  style:
                      const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
