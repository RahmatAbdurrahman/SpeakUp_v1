import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pressable_button.dart';
import 'onboarding_data.dart';

class OnboardingResult {
  const OnboardingResult(this.answers);
  final Map<String, dynamic> answers;

  bool get isMinor {
    final usia = answers['usia'];
    return usia is String && minorAgeOptions.contains(usia);
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.questions,
    required this.stageLabel,
    required this.skippable,
    required this.onDone,
    this.initialAnswers = const {},
  });

  final List<OnboardingQuestion> questions;
  final String stageLabel;
  final bool skippable;
  final Map<String, dynamic> initialAnswers;
  final void Function(Map<String, dynamic> answers) onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late int _index = 0;
  late Map<String, dynamic> _answers = Map.of(widget.initialAnswers);
  bool _forward = true;
  final Map<String, TextEditingController> _controllers = {};

  OnboardingQuestion get _q => widget.questions[_index];
  dynamic get _val => _answers[_q.id];

  TextEditingController _controllerFor(String key, String initial) {
    return _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: initial),
    );
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _setAns(dynamic v) => setState(() => _answers = {..._answers, _q.id: v});

  void _toggleMulti(String opt) {
    final list = List<String>.from((_val as List?) ?? const []);
    if (list.contains(opt)) {
      list.remove(opt);
    } else {
      list.add(opt);
    }
    _setAns(list);
  }

  void _next() {
    if (_index == widget.questions.length - 1) {
      widget.onDone(_answers);
      return;
    }
    setState(() {
      _forward = true;
      _index++;
    });
  }

  bool get _canProceed {
    if (widget.skippable) return true;
    if (_q.type == QuestionType.multi) return true;
    return _val != null && _val != '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.stageLabel.toUpperCase()} · ${_index + 1}/${widget.questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  color: AppColors.muted,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              ProgressDots(total: widget.questions.length, index: _index),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offsetAnim = Tween<Offset>(
                      begin: Offset(_forward ? 0.14 : -0.14, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: offsetAnim,
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_q.id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _q.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: AppColors.deep,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildInput(),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (widget.skippable)
                    TextButton(
                      onPressed: _next,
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
                      onPressed: _canProceed ? _next : null,
                      disabled: !_canProceed,
                      child: Text(
                        _index == widget.questions.length - 1
                            ? 'Selesai'
                            : 'Lanjut',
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

  Widget _buildInput() {
    switch (_q.type) {
      case QuestionType.text:
        return TextField(
          controller: _controllerFor(_q.id, _val as String? ?? ''),
          onChanged: _setAns,
          decoration: InputDecoration(
            hintText: _q.placeholder,
            filled: true,
            fillColor: AppColors.card,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.border, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        );
      case QuestionType.single:
        return Column(
          children: _q.options!
              .map(
                (opt) => OptionRow(
                  label: opt,
                  selected: _val == opt,
                  onTap: () => _setAns(opt),
                ),
              )
              .toList(),
        );
      case QuestionType.multi:
        final selected = List<String>.from((_val as List?) ?? const []);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_q.hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _q.hint!,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _q.options!
                  .map(
                    (opt) => AppChip(
                      label: opt,
                      selected: selected.contains(opt),
                      onTap: () => _toggleMulti(opt),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      case QuestionType.scale:
        return _ScaleSelector(value: _val as int?, onChanged: _setAns);
      case QuestionType.yesNoText:
        final map = (_val as Map?) ?? const {};
        final yn = map['yn'] as String?;
        final story = map['story'] as String? ?? '';
        return Column(
          children: [
            Row(
              children: ['Ya', 'Tidak'].map((opt) {
                final sel = yn == opt;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: opt == 'Ya' ? 12 : 0),
                    child: GestureDetector(
                      onTap: () => _setAns({
                        'yn': opt,
                        'story': opt == 'Ya' ? story : null,
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.primary : AppColors.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: sel ? AppColors.primary : AppColors.border,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            opt,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: sel ? Colors.white : AppColors.deep,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              child: yn == 'Ya'
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: TextField(
                        maxLines: 3,
                        controller: _controllerFor('${_q.id}_story', story),
                        onChanged: (v) => _setAns({'yn': 'Ya', 'story': v}),
                        decoration: InputDecoration(
                          hintText: 'Cerita singkat kalau kamu mau (opsional)',
                          filled: true,
                          fillColor: AppColors.card,
                          contentPadding: const EdgeInsets.all(16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
    }
  }
}

class _ScaleSelector extends StatelessWidget {
  const _ScaleSelector({required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 8,
      children: List.generate(10, (i) {
        final n = i + 1;
        final selected = value == n;
        return GestureDetector(
          onTap: () => onChanged(n),
          child: AnimatedScale(
            scale: selected ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              width: 30,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  '$n',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: selected ? Colors.white : AppColors.deep,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
