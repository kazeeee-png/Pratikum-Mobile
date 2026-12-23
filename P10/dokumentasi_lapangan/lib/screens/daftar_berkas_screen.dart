import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import 'detail_foto_screen.dart';

class DaftarBerkasScreen extends StatefulWidget {
  const DaftarBerkasScreen({super.key});
  @override
  State<DaftarBerkasScreen> createState() => _DaftarBerkasScreenState();
}

enum _UrutanBerkas {
  tanggalTerbaru,
  tanggalTerlama,
  ukuranTerbesar,
  ukuranTerkecil,
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<(File, int, DateTime)>> _berkasFuture;
  final TextEditingController _pencarianController = TextEditingController();
  String _kataKunci = '';
  _UrutanBerkas _urutan = _UrutanBerkas.tanggalTerbaru;

  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  Future<List<(File, int, DateTime)>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final hasil = <(File, int, DateTime)>[];
    for (final b in berkas) {
      final stat = await b.stat();
      hasil.add((b, stat.size, stat.modified));
    }
    return hasil;
  }

  void _segarkan() {
    setState(() {
      _berkasFuture = _muatBerkas();
    });
  }

  bool _berkasGambar(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  List<(File, int, DateTime)> _urutkanBerkas(
    List<(File, int, DateTime)> sumber,
  ) {
    final salinan = List<(File, int, DateTime)>.from(sumber);
    switch (_urutan) {
      case _UrutanBerkas.tanggalTerbaru:
        salinan.sort((a, b) => b.$3.compareTo(a.$3));
      case _UrutanBerkas.tanggalTerlama:
        salinan.sort((a, b) => a.$3.compareTo(b.$3));
      case _UrutanBerkas.ukuranTerbesar:
        salinan.sort((a, b) => b.$2.compareTo(a.$2));
      case _UrutanBerkas.ukuranTerkecil:
        salinan.sort((a, b) => a.$2.compareTo(b.$2));
    }
    return salinan;
  }

  Future<void> _backupCatatan() async {
    final provider = context.read<DokumentasiProvider>();
    final path = await provider.backupCatatanJson();
    if (!mounted) return;
    final pesan = path != null
        ? 'Backup tersimpan: ${namaBerkas(path)}'
        : (provider.pesanError ?? 'Gagal membuat backup catatan.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
    if (path != null) _segarkan();
  }

  Future<void> _restoreCatatan() async {
    final provider = context.read<DokumentasiProvider>();
    final daftarBackup = await provider.daftarBackupJson();
    if (!mounted) return;
    if (daftarBackup.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada berkas backup catatan JSON.')),
      );
      return;
    }
    final terpilih = await showDialog<File>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih Backup JSON'),
        children: daftarBackup
            .map(
              (file) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, file),
                child: Text(namaBerkas(file.path)),
              ),
            )
            .toList(),
      ),
    );
    if (terpilih == null || !mounted) return;
    final berhasil = await provider.pulihkanCatatanJson(terpilih.path);
    if (!mounted) return;
    final pesan = berhasil
        ? 'Catatan berhasil dipulihkan dari ${namaBerkas(terpilih.path)}.'
        : (provider.pesanError ?? 'Gagal memulihkan catatan.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
    if (berhasil) _segarkan();
  }

  Future<void> _konfirmasiHapus(File berkas) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Berkas'),
        content: Text('Hapus ${namaBerkas(berkas.path)} dari penyimpanan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    await context.read<DokumentasiProvider>().hapusBerkasDariPath(berkas.path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Berkas dihapus dari penyimpanan.')),
    );
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          PopupMenuButton<_UrutanBerkas>(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan berkas',
            initialValue: _urutan,
            onSelected: (pilihan) => setState(() => _urutan = pilihan),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _UrutanBerkas.tanggalTerbaru,
                child: Text('Tanggal terbaru'),
              ),
              PopupMenuItem(
                value: _UrutanBerkas.tanggalTerlama,
                child: Text('Tanggal terlama'),
              ),
              PopupMenuItem(
                value: _UrutanBerkas.ukuranTerbesar,
                child: Text('Ukuran terbesar'),
              ),
              PopupMenuItem(
                value: _UrutanBerkas.ukuranTerkecil,
                child: Text('Ukuran terkecil'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.backup),
            tooltip: 'Backup JSON',
            onPressed: _backupCatatan,
          ),
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Restore JSON',
            onPressed: _restoreCatatan,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _pencarianController,
              decoration: InputDecoration(
                hintText: 'Cari nama berkas...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kataKunci.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _pencarianController.clear();
                          setState(() => _kataKunci = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (nilai) => setState(() => _kataKunci = nilai.trim()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<(File, int, DateTime)>>(
              future: _berkasFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal membaca berkas: ${snapshot.error}'),
                  );
                }
                final daftar = snapshot.data ?? [];
                if (daftar.isEmpty) {
                  return const Center(
                    child: Text('Belum ada berkas di penyimpanan permanen.'),
                  );
                }
                final query = _kataKunci.toLowerCase();
                final terfilter = _urutkanBerkas(
                  query.isEmpty
                      ? daftar
                      : daftar
                            .where(
                              (item) => namaBerkas(
                                item.$1.path,
                              ).toLowerCase().contains(query),
                            )
                            .toList(),
                );
                if (terfilter.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada berkas yang cocok.'),
                  );
                }
                return ListView.builder(
                  itemCount: terfilter.length,
                  itemBuilder: (context, indeks) {
                    final (berkas, ukuran, diubah) = terfilter[indeks];
                    final gambar = _berkasGambar(berkas.path);

                    return ListTile(
                      leading: gambar
                          ? Image.file(
                              berkas,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.description, size: 40),
                      title: Text(namaBerkas(berkas.path)),
                      subtitle: Text(
                        '${formatUkuran(ukuran)} • ${formatTanggal(diubah)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        tooltip: 'Hapus berkas',
                        onPressed: () => _konfirmasiHapus(berkas),
                      ),
                      onTap: gambar
                          ? () {
                              final provider = context
                                  .read<DokumentasiProvider>();
                              final cocok = provider.daftarFoto.where(
                                (item) => item.pathTampil == berkas.path,
                              );

                              if (cocok.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Metadata foto tidak ditemukan.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              final foto = cocok.first;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailFotoScreen(
                                    foto: foto,
                                    pathFoto: foto.pathTampil,
                                  ),
                                ),
                              );
                            }
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
