import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../config/environment_3d_config.dart';
import '../theme/colors.dart';

/// TASK-D3 — render environment 3D per kategori simulasi (Kelas/Lomba/
/// Interview; Spontan sengaja tidak punya environment, lihat PRD.md Bagian 4).
/// Fallback ke placeholder gradient+ikon kalau kategori belum ada model
/// terkonfigurasi (lihat Environment3DConfig).
class Environment3DView extends StatelessWidget {
  const Environment3DView({
    super.key,
    required this.kategori,
    required this.envLabel,
    required this.icon,
    required this.tint,
  });

  final String kategori;
  final String envLabel;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final modelUrl = Environment3DConfig.modelFor(kategori);
    if (modelUrl == null || modelUrl.isEmpty) {
      return _EnvironmentPlaceholder(envLabel: envLabel, icon: icon, tint: tint);
    }
    return ModelViewer(
      key: ValueKey(modelUrl),
      src: modelUrl,
      backgroundColor: AppColors.deep,
      autoRotate: true,
      autoRotateDelay: 0,
      rotationPerSecond: '8deg',
      cameraControls: true,
      disableZoom: false,
    );
  }
}

class _EnvironmentPlaceholder extends StatelessWidget {
  const _EnvironmentPlaceholder({required this.envLabel, required this.icon, required this.tint});

  final String envLabel;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(colors: [tint.withValues(alpha: 0.22), AppColors.deep], radius: 0.9),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: tint.withValues(alpha: 0.7)),
            const SizedBox(height: 8),
            Text('Environment 3D: $envLabel', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
