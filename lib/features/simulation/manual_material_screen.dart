import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import '../../data/simulation_repository.dart';
import '../shell/categories.dart';
import 'prep_screen.dart';
import 'live_simulation_screen.dart';

/// Edge case 11.1: Gemini gagal ekstrak teks dari PDF/CV (mis. hasil scan
/// gambar) — client fallback ke text-area manual, sesi TIDAK dibatalkan
/// (lihat api-contract.yaml, TASK-B2/B3).
class ManualMaterialScreen extends StatefulWidget {
  const ManualMaterialScreen({super.key, required this.category, required this.simulationId, required this.reason});
  final SimCategory category;
  final String simulationId;
  final String reason;

  bool get _isInterview => category.key == 'interview';

  @override
  State<ManualMaterialScreen> createState() => _ManualMaterialScreenState();
}

class _ManualMaterialScreenState extends State<ManualMaterialScreen> {
  final _controller = TextEditingController();
  final _repo = SimulationRepository();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await _repo.saveManualMaterial(
        simulationId: widget.simulationId,
        text: _controller.text.trim(),
        isInterview: widget._isInterview,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PrepScreen(
            category: widget.category,
            onNext: (ctx, controller) => Navigator.of(ctx).pushReplacement(
              MaterialPageRoute(
                builder: (_) => LiveSimulationScreen(
                  category: widget.category,
                  isDaily: false,
                  controller: controller,
                  simulationId: widget.simulationId,
                  notes: widget._isInterview ? null : _controller.text.trim(),
                ),
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TopBar(title: 'Isi Manual', onBack: () => Navigator.of(context).pop()),
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: AppColors.goldBg, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.gold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget._isInterview
                            ? 'AI belum bisa baca file CV/portofolio kamu (${widget.reason}). Tulis ringkasan pengalamanmu manual di bawah — sesi tetap lanjut.'
                            : 'AI belum bisa baca file PDF kamu (${widget.reason}). Tulis poin-poin materimu manual di bawah — sesi tetap lanjut.',
                        style: const TextStyle(fontSize: 12, color: AppColors.deep, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    hintText: widget._isInterview
                        ? 'Ringkas pengalaman & skill relevanmu di sini...'
                        : 'Tulis poin-poin materi presentasimu di sini...',
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PressableButton(
                onPressed: _saving ? null : _submit,
                disabled: _saving,
                child: const Text('Lanjut ke Persiapan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
