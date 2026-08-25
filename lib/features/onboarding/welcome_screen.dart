import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/pressable_button.dart';

class _Slide {
  const _Slide(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    Icons.mic_rounded,
    'Dari takut jadi berani ngomong',
    'SpeakUp bantu kamu melatih public speaking lewat simulasi AI, bertahap sesuai levelmu.',
  ),
  _Slide(
    Icons.account_balance_rounded,
    'Simulasi audiens virtual yang terasa nyata',
    'Latihan di ruang kelas, auditorium, sampai ruang wawancara — lengkap dengan tekanan yang bisa disesuaikan.',
  ),
  _Slide(
    Icons.auto_awesome_rounded,
    'Feedback personal dari AI, tiap sesi',
    'Analisis kejelasan bicara, bahasa tubuh, sampai kesesuaian materi — supaya kamu tau persis apa yang perlu diperbaiki.',
  ),
];

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slides.length - 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final slide = _slides[i];
                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        double page = i.toDouble();
                        if (_controller.positions.isNotEmpty &&
                            _controller.page != null) {
                          page = _controller.page!;
                        }
                        final delta = (page - i).clamp(-1, 1).toDouble();
                        return Opacity(
                          opacity: 1 - delta.abs() * 0.5,
                          child: Transform.translate(
                            offset: Offset(delta * 40, 0),
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: const BoxDecoration(
                              color: AppColors.coralBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              slide.icon,
                              size: 40,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 19,
                              color: AppColors.deep,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            slide.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_slides.length, (i) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
              ),
              Row(
                children: [
                  if (!_isLast)
                    TextButton(
                      onPressed: widget.onDone,
                      child: const Text(
                        'Lewati',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  Expanded(
                    child: PressableButton(
                      onPressed: () {
                        if (_isLast) {
                          widget.onDone();
                        } else {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      child: Text(
                        _isLast ? 'Mulai' : 'Lanjut',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
