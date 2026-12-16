import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

enum _UrutanFoto { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _selectedIds = {};
  String _kueri = '';
  _UrutanFoto _urutan = _UrutanFoto.terbaru;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final fotos = provider.daftarFoto
        .where(
          (foto) =>
              foto.judul.toLowerCase().contains(_kueri.trim().toLowerCase()),
        )
        .toList();
    fotos.sort((a, b) {
      switch (_urutan) {
        case _UrutanFoto.terbaru:
          return b.waktuAmbil.compareTo(a.waktuAmbil);
        case _UrutanFoto.terlama:
          return a.waktuAmbil.compareTo(b.waktuAmbil);
        case _UrutanFoto.judulAZ:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case _UrutanFoto.judulZA:
          return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIds.isEmpty
              ? 'Dokumentasi Lapangan'
              : '${_selectedIds.length} dipilih',
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (_selectedIds.length == 1)
            IconButton(
              tooltip: 'Ubah Judul',
              onPressed: () {
                final foto = provider.daftarFoto.firstWhere(
                  (item) => item.id == _selectedIds.first,
                );
                _tampilkanDialogUbahJudul(context, provider, foto);
              },
              icon: const Icon(Icons.edit),
            ),
          if (_selectedIds.isNotEmpty)
            IconButton(
              tooltip: 'Hapus pilihan',
              onPressed: () => _hapusTerpilih(context, provider),
              icon: const Icon(Icons.delete),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Cari judul foto',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) => setState(() => _kueri = value),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: 'Urutkan foto',
                  child: DropdownButton<_UrutanFoto>(
                    value: _urutan,
                    onChanged: (value) {
                      if (value != null) setState(() => _urutan = value);
                    },
                    items: const [
                      DropdownMenuItem(
                        value: _UrutanFoto.terbaru,
                        child: Text('Terbaru'),
                      ),
                      DropdownMenuItem(
                        value: _UrutanFoto.terlama,
                        child: Text('Terlama'),
                      ),
                      DropdownMenuItem(
                        value: _UrutanFoto.judulAZ,
                        child: Text('Judul A–Z'),
                      ),
                      DropdownMenuItem(
                        value: _UrutanFoto.judulZA,
                        child: Text('Judul Z–A'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: provider.kosong
                ? const EmptyState()
                : fotos.isEmpty
                ? const Center(child: Text('Tidak ada foto yang cocok.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                    itemCount: fotos.length,
                    itemBuilder: (context, indeks) {
                      final foto = fotos[indeks];
                      return _itemGaleri(context, provider, foto);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: _selectedIds.isEmpty
          ? FloatingActionButton(
              onPressed: provider.sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: provider.sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            )
          : null,
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _selectedIds.isEmpty
          ? DismissDirection.endToStart
          : DismissDirection.none,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Foto "${foto.judul}" dihapus')));
      },
      child: FotoCard(
        foto: foto,
        dipilih: _selectedIds.contains(foto.id),
        onTap: () {
          if (_selectedIds.isEmpty) {
            _bukaDetail(context, foto);
          } else {
            _alihPilihan(foto.id);
          }
        },
        onLongPress: () => _tekanLama(context, provider, foto),
      ),
    );
  }

  void _alihPilihan(String id) {
    setState(() {
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _tekanLama(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    if (_selectedIds.isNotEmpty) {
      _alihPilihan(foto.id);
      return;
    }
    setState(() => _selectedIds.add(foto.id));
    _tampilkanOpsi(context, provider, foto);
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final judul = await showDialog<String>(
      context: context,
      builder: (_) => _DialogUbahJudul(judulAwal: foto.judul),
    );
    if (judul != null) provider.ubahJudul(foto.id, judul);
  }

  void _tampilkanOpsi(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Ubah Judul'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tampilkanDialogUbahJudul(context, provider, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Lihat Detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaDetail(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Batalkan Seleksi'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                setState(_selectedIds.clear);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _hapusTerpilih(
    BuildContext context,
    DokumentasiProvider provider,
  ) async {
    final ids = Set<String>.of(_selectedIds);
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus ${ids.length} foto dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    provider.hapusBanyak(ids);
    setState(_selectedIds.clear);
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahDariGaleri(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahDariGaleri(BuildContext context) async {
    final status = await mintaIzinGaleri();
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    await context.read<DokumentasiProvider>().tambahDariGaleri();
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}

class _DialogUbahJudul extends StatefulWidget {
  const _DialogUbahJudul({required this.judulAwal});

  final String judulAwal;

  @override
  State<_DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<_DialogUbahJudul> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Judul foto',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isEmpty) {
              setState(() => _errorText = 'Judul tidak boleh kosong');
            } else {
              Navigator.of(context).pop(value);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
