import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Pratinjau langsung dari kamera belakang perangkat.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  String? _pesanError;
  bool _memuat = true;
  bool _mengambilFoto = false;
  bool _izinDitolakPermanen = false;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  Future<void> _inisialisasiKamera() async {
    final controllerLama = _controller;
    _controller = null;
    if (controllerLama != null) await controllerLama.dispose();
    if (!mounted) return;
    setState(() {
      _memuat = true;
      _pesanError = null;
      _izinDitolakPermanen = false;
    });

    try {
      final status = await mintaIzinKamera();
      if (!mounted) return;
      if (status != StatusIzin.diizinkan) {
        setState(() {
          _memuat = false;
          _izinDitolakPermanen = status == StatusIzin.ditolakPermanen;
          _pesanError = 'Izin kamera diperlukan untuk mengambil foto.';
        });
        return;
      }

      final cameras = await availableCameras();
      final kameraBelakang = cameras.where(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
      );
      if (kameraBelakang.isEmpty) {
        throw StateError('Kamera belakang tidak tersedia.');
      }
      final controller = CameraController(
        kameraBelakang.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
      if (!mounted) return;
      setState(() => _memuat = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesanError = 'Kamera tidak dapat dibuka: $error';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    setState(() => _mengambilFoto = true);
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;
      final provider = context.read<DokumentasiProvider>();
      final berhasil = await provider.tambahFotoDariCache(hasil.path);
      if (!mounted) return;
      if (!berhasil) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.pesanError ?? 'Gagal menyimpan foto.'),
          ),
        );
        setState(() => _mengambilFoto = false);
        return;
      }
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $error')));
      setState(() => _mengambilFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _pesanError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_pesanError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    if (_izinDitolakPermanen)
                      TextButton(
                        onPressed: bukaPengaturanAplikasi,
                        child: const Text('Buka Pengaturan'),
                      ),
                    TextButton(
                      onPressed: _inisialisasiKamera,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                if (controller != null)
                  Center(child: CameraPreview(controller)),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: FloatingActionButton(
                      onPressed: _mengambilFoto ? null : _ambilFoto,
                      tooltip: 'Ambil foto',
                      child: _mengambilFoto
                          ? const CircularProgressIndicator()
                          : const Icon(Icons.camera_alt),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
