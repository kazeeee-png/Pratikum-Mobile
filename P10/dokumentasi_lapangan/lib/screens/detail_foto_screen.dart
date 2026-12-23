import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';

class DetailFotoScreen extends StatelessWidget {
  final FotoDokumentasi foto;
  final String pathFoto;
  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });
  Future<void> _eksporKeGaleri(BuildContext context) async {
    final provider = context.read<DokumentasiProvider>();
    final berhasil = await provider.eksporKeGaleriPublik(foto);
    if (!context.mounted) return;
    final pesan = berhasil
        ? 'Foto berhasil diekspor ke galeri publik.'
        : (provider.pesanError ?? 'Gagal mengekspor foto.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final berkas = File(pathFoto);
    return Scaffold(
      appBar: AppBar(
        title: Text(foto.judul),
        actions: [
          IconButton(
            icon: const Icon(Icons.save_alt),
            tooltip: 'Ekspor ke Galeri',
            onPressed: () => _eksporKeGaleri(context),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              child: Image.file(
                berkas,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Text('Berkas foto tidak ditemukan di penyimpanan.'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (foto.keterangan.isNotEmpty) Text(foto.keterangan),
                Text('Diambil: ${formatTanggal(foto.waktuAmbil)}'),
                const SizedBox(height: 8),
                Text(
                  'Path: $pathFoto',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
