/// TASK-D3 — URL model glTF/GLB per kategori. `null`/kosong berarti belum
/// ada aset untuk kategori itu — `Environment3DView` otomatis fallback ke
/// placeholder gradient+ikon (yang sebelumnya jadi satu-satunya tampilan).
///
/// `model_viewer_plus` (dipakai di sini) menerima `src` berupa:
/// - URL https:// langsung (paling gampang buat coba model Sketchfab kamu —
///   export sebagai .glb, host di mana saja yang bisa diakses publik)
/// - path asset lokal (`assets/models/nama.glb`) — kalau pakai ini, WAJIB
///   didaftarkan juga di pubspec.yaml bagian `flutter: assets:`, kalau tidak
///   build gagal karena file "ada di config tapi tidak ada di assets".
///
/// Kenapa model_viewer_plus, bukan flutter_scene yang disebut ARCHITECTURE.md:
/// flutter_scene butuh Flutter channel master (Flutter GPU, experimental),
/// proyek ini sengaja tetap di stable — lihat diskusi saat fitur ini dibangun.
///
/// Model final (TASK-D3), semua CC BY — kreditnya WAJIB ditampilkan di suatu
/// layar (mis. About/Credits) sesuai syarat lisensi:
/// - kelas: "Basic Classroom" by Kibele — https://sketchfab.com/3d-models/basic-classroom-f65b9ca6e1c443aab928c7b0f4541570
/// - lomba: "Theater Cinema Auditorium (Style 1 of 2)" by jimbogies — https://sketchfab.com/3d-models/theater-cinema-auditorium-style-1-of-2-36cb0c4af0f94f9ca233658204858305
/// - interview: "Meeting room" by Titank_Crealis — https://sketchfab.com/3d-models/meeting-room-3fd65e8b05da4b9a94d287ae3f676fd1
/// Di-hosting di Supabase Storage bucket publik `environment-models`.
class Environment3DConfig {
  Environment3DConfig._();

  static const _baseUrl =
      'https://srtgacuiwtqlmayiqlbt.supabase.co/storage/v1/object/public/environment-models';

  static const Map<String, String?> _modelUrlByCategory = {
    'kelas': '$_baseUrl/kelas.glb',
    'lomba': '$_baseUrl/lomba.glb',
    'interview': '$_baseUrl/interview.glb',
  };

  static String? modelFor(String kategori) => _modelUrlByCategory[kategori];
}
