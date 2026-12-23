import 'package:image_picker/image_picker.dart';

/// Service akses kamera dan galeri perangkat.
///
/// Hasil tangkapan dikompresi dengan [maxWidth] dan [imageQuality]
/// agar berkas foto tidak terlalu besar. Method mengembalikan
/// path berkas foto, atau null apabila pengguna membatalkan.
class KameraService {
  final ImagePicker _picker = ImagePicker();
  static const double lebarMaksimum = 1280;
  static const int kualitasGambar = 75;

  /// Mengambil foto baru dari kamera perangkat dengan kompresi sebelum simpan.
  Future<String?> ambilDariKamera() async {
    final XFile? hasil = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: lebarMaksimum,
      imageQuality: kualitasGambar,
    );
    return hasil?.path;
  }

  /// Memilih foto yang sudah ada dari galeri perangkat dengan kompresi sebelum simpan.
  Future<String?> pilihDariGaleri() async {
    final XFile? hasil = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: lebarMaksimum,
      imageQuality: kualitasGambar,
    );
    return hasil?.path;
  }
}
