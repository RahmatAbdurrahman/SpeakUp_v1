import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/common.dart';
import '../categories.dart';

class SkenarioTab extends StatelessWidget {
  const SkenarioTab({super.key, required this.onPickCategory});
  final void Function(SimCategory) onPickCategory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      children: [
        const SectionTitle('Ruangan 3D'),
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Pilih kategori untuk mulai simulasi baru',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ),
        Row(
          children: categories.map((c) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: c == categories.last ? 0 : 8),
                child: _CategoryTile(
                  category: c,
                  onTap: () => onPickCategory(c),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 28),
        const SectionTitle('Perpustakaan PDF & Notes'),
        const ListRow(
          icon: Icons.description_rounded,
          iconBg: AppColors.primary,
          title: 'Sidang Skripsi - Bab 4',
          subtitle: 'Diunggah 2 hari lalu',
        ),
        const ListRow(
          icon: Icons.description_rounded,
          iconBg: AppColors.mint,
          title: 'Pitch Deck Lomba KWU',
          subtitle: 'Diunggah minggu lalu',
        ),
      ],
    );
  }
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({required this.category, required this.onTap});
  final SimCategory category;
  final VoidCallback onTap;

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: widget.category.bg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(widget.category.icon, size: 22, color: widget.category.fg),
              const SizedBox(height: 6),
              Text(
                widget.category.shortLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  color: AppColors.deep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
