import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import '../shell/categories.dart';
import 'prep_screen.dart';
import 'live_simulation_screen.dart';

class NotesPreviewScreen extends StatelessWidget {
  const NotesPreviewScreen({super.key, required this.category, required this.simulationId, required this.content});
  final SimCategory category;
  final String simulationId;

  /// Hasil nyata dari generate-notes (Kelas/Lomba, ditampilkan) atau
  /// analyze-cv (Interview — tetap dikirim balik oleh Edge Function, tapi
  /// khusus di sini cuma dipakai untuk pesan konfirmasi, bukan ditampilkan
  /// verbatim, karena candidate_context memang TIDAK boleh dibaca user
  /// mentah-mentah selama simulasi — lihat ARCHITECTURE.md).
  final String content;

  bool get _isInterview => category.key == 'interview';

  List<String> get _points {
    final lines = content
        .split('\n')
        .map((l) => l.trim().replaceFirst(RegExp(r'^[-•*]\s*'), ''))
        .where((l) => l.isNotEmpty)
        .toList();
    return lines.isEmpty ? [content] : lines;
  }

  @override
  Widget build(BuildContext context) {
    final points = _isInterview
        ? const [
            'AI Coach sudah membaca pengalamanmu — pertanyaan wawancara nanti akan personal, disesuaikan sama CV/portofolio kamu.',
            'Konteks ini sengaja tidak ditampilkan verbatim di sini (bukan notes yang kamu baca saat wawancara).',
          ]
        : _points;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopBar(title: _isInterview ? 'AI Coach Siap' : 'Notes dari Gemini', onBack: () => Navigator.of(context).pop()),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 8), child: child)),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppColors.purpleBg, borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.purple)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isInterview
                              ? 'AI Coach udah baca CV/portofolio kamu — pertanyaan wawancara nanti disesuaikan sama pengalamanmu, bukan dibaca dari notes.'
                              : 'Dibuat otomatis dari PDF kamu — muncul sebagai contekan ringan selama simulasi.',
                          style: const TextStyle(fontSize: 11, color: AppColors.deep, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                  child: ListView(
                    children: points.asMap().entries.map((e) {
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 350 + e.key * 150),
                        curve: Curves.easeOutCubic,
                        builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset((1 - t) * 12, 0), child: child)),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                margin: const EdgeInsets.only(top: 1),
                                decoration: BoxDecoration(
                                  color: _isInterview ? AppColors.purpleBg : AppColors.coralBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${e.key + 1}',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _isInterview ? AppColors.purple : AppColors.primary),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(e.value, style: const TextStyle(fontSize: 12, color: AppColors.deep, height: 1.4))),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PressableButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PrepScreen(
                      category: category,
                      onNext: (ctx, controller) => Navigator.of(ctx).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => LiveSimulationScreen(
                            category: category,
                            isDaily: false,
                            controller: controller,
                            simulationId: simulationId,
                            notes: _isInterview ? null : content,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Lanjut ke Persiapan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
