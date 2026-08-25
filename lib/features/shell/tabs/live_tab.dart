import 'package:flutter/material.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/live_dot.dart';
import '../../../data/live_repository.dart';
import '../../live/match_partner_screen.dart';
import '../../live/watch_live_screen.dart';
import '../categories.dart';

class LiveTab extends StatefulWidget {
  const LiveTab({super.key});

  @override
  State<LiveTab> createState() => _LiveTabState();
}

typedef _LiveTabData = (List<Map<String, dynamic>>, List<Map<String, dynamic>>);

class _LiveTabState extends State<LiveTab> {
  final _repo = LiveRepository();
  late Future<_LiveTabData> _data = _load();

  Future<_LiveTabData> _load() async {
    final rooms = await _repo.listLiveRooms();
    final leaderboard = await _repo.weeklyLeaderboard();
    return (rooms, leaderboard);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  SimCategory? _categoryFor(String kategori) {
    for (final c in categories) {
      if (c.key == kategori) return c;
    }
    return null;
  }

  void _openRoomActions(Map<String, dynamic> room) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(999))),
              ListRow(
                icon: Icons.visibility_rounded,
                iconBg: AppColors.mint,
                title: 'Tonton',
                subtitle: 'Gabung sebagai viewer',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => WatchLiveScreen(room: room)));
                },
              ),
              ListRow(
                icon: Icons.flag_rounded,
                iconBg: AppColors.gold,
                title: 'Laporkan',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _reportFlow(room);
                },
              ),
              ListRow(
                icon: Icons.block_rounded,
                iconBg: AppColors.liveRed,
                title: 'Blokir',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _blockFlow(room);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reportFlow(Map<String, dynamic> room) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Laporkan pengguna'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Ceritakan alasan laporanmu...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (!mounted || reason == null || reason.isEmpty) return;
    try {
      await _repo.reportUser(reportedUserId: room['host_id'] as String, roomId: room['id'] as String, reason: reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan terkirim — tim kami meninjau dalam 48 jam (SLA).')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengirim laporan: $e')));
    }
  }

  Future<void> _blockFlow(Map<String, dynamic> room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Blokir pengguna ini?'),
        content: Text('${room['nama_panggilan']} tidak akan muncul lagi di Live Room kamu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Blokir')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await _repo.blockUser(room['host_id'] as String);
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memblokir: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_LiveTabData>(
      future: _data,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (rooms, leaderboard) = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
            children: [
              const SectionTitle('Live Sekarang'),
              if (rooms.isEmpty)
                const _EmptyLiveRooms()
              else
                ...rooms.map((r) {
                  final kategori = r['kategori'] as String;
                  final cat = _categoryFor(kategori);
                  return ListRow(
                    icon: cat?.icon ?? Icons.groups_rounded,
                    iconBg: cat?.fg ?? AppColors.primary,
                    title: '${r['nama_panggilan']} — ${cat?.label ?? kategori}',
                    subtitle: r['bidang'] as String?,
                    trailing: _ViewerBadge(count: (r['viewer_count'] as num?)?.toInt() ?? 0),
                    onTap: () => _openRoomActions(r),
                  );
                }),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MatchPartnerScreen())),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(color: AppColors.purpleBg, borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    children: [
                      const Icon(Icons.groups_rounded, size: 22, color: AppColors.purple),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Match Partner', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.deep)),
                            Text('Latihan duet sesuai Speaking DNA-mu', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Papan Peringkat Mingguan'),
              if (leaderboard.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Belum ada data minggu ini — selesaikan sesi latihan buat masuk papan peringkat!',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                )
              else
                ...leaderboard.asMap().entries.map(
                      (e) => _LeaderboardRow(
                        rank: e.key + 1,
                        name: e.value['nama_panggilan'] as String,
                        score: ((e.value['avg_skor'] as num?) ?? 0).round(),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyLiveRooms extends StatelessWidget {
  const _EmptyLiveRooms();

  /// Edge case 11.3 — live room kosong.
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
      child: const Column(
        children: [
          Icon(Icons.groups_outlined, size: 28, color: AppColors.muted),
          SizedBox(height: 8),
          Text('Belum ada yang live sekarang', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.deep)),
          SizedBox(height: 2),
          Text('Coba lagi nanti, atau jadi yang pertama Go Live!', style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _ViewerBadge extends StatelessWidget {
  const _ViewerBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: AppColors.liveRedBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LiveDot(size: 6),
          const SizedBox(width: 4),
          Text('$count', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: AppColors.liveRed)),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.name, required this.score});
  final int rank;
  final String name;
  final int score;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + rank * 120),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset((1 - t) * 16, 0), child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            SizedBox(width: 20, child: Text('$rank', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.muted))),
            const SizedBox(width: 12),
            Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.deep))),
            Text('$score', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
