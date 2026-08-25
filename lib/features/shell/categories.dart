import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';

class SimCategory {
  const SimCategory(this.key, this.label, this.shortLabel, this.icon, this.bg, this.fg, this.envLabel);
  final String key;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color bg;
  final Color fg;
  final String envLabel;
}

const categories = <SimCategory>[
  SimCategory('kelas', 'Presentasi Kelas', 'Kelas', Icons.school_rounded, AppColors.coralBg, AppColors.primary, 'Ruang Kelas'),
  SimCategory('lomba', 'Pitching Lomba', 'Lomba', Icons.account_balance_rounded, AppColors.mintBg, AppColors.mint, 'Auditorium'),
  SimCategory('interview', 'Interview Kerja/Beasiswa', 'Interview', Icons.work_rounded, AppColors.purpleBg, AppColors.purple, 'Ruang Wawancara'),
];
