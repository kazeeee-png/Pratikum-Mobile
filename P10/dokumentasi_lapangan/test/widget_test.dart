import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:dokumentasi_lapangan/main.dart';
import 'package:dokumentasi_lapangan/models/foto_dokumentasi.dart';
import 'package:dokumentasi_lapangan/providers/dokumentasi_provider.dart';
import 'package:dokumentasi_lapangan/screens/daftar_berkas_screen.dart';
import 'package:dokumentasi_lapangan/screens/detail_foto_screen.dart';
import 'package:dokumentasi_lapangan/screens/galeri_screen.dart';
import 'package:dokumentasi_lapangan/services/penyimpanan_service.dart';
import 'package:dokumentasi_lapangan/utils/format_ukuran.dart';

/// PenyimpananService palsu untuk pengujian unit/widget tanpa platform channel.
class _FakePenyimpananService extends PenyimpananService {
  _FakePenyimpananService(this._dir);

  final Directory _dir;

  @override
  Future<Directory> direktoriPermanen() async {
    if (!await _dir.exists()) {
      await _dir.create(recursive: true);
    }
    return _dir;
  }
}

/// PenyimpananService in-memory untuk widget test tanpa I/O nyata di fake async.
class _InMemoryPenyimpananService extends PenyimpananService {
  _InMemoryPenyimpananService({this.berkasList = const []});

  final List<File> berkasList;

  @override
  Future<List<FotoDokumentasi>> bacaCatatanJson() async => [];

  @override
  Future<void> simpanCatatanJson(List<FotoDokumentasi> daftar) async {}

  @override
  Future<List<File>> daftarBerkas() async => berkasList;
}

void main() {
  testWidgets('menampilkan galeri kosong pada DokumentasiLapanganApp', (
    WidgetTester tester,
  ) async {
    final provider = DokumentasiProvider(
      penyimpananService: _InMemoryPenyimpananService(),
    );
    await provider.muatDariPenyimpanan();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: GaleriScreen()),
      ),
    );

    expect(find.text('Dokumentasi Lapangan'), findsOneWidget);
    expect(
      find.text('Belum ada foto. Ambil foto pertama Anda.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Daftar Berkas'), findsOneWidget);
    expect(find.byTooltip('Pilih dari Galeri'), findsOneWidget);
    expect(find.byTooltip('Ambil Foto'), findsOneWidget);
  });

  test('DokumentasiLapanganApp dapat dibangun', () {
    expect(const DokumentasiLapanganApp(), isA<StatelessWidget>());
  });

  test('model FotoDokumentasi mendukung pathTampil, copyWith, dan JSON', () {
    final waktu = DateTime(2026, 12, 24, 10, 30);
    final foto = FotoDokumentasi(
      id: '100',
      pathFoto: '/cache/foto.jpg',
      judul: 'Survey Awal',
      keterangan: 'Catatan awal',
      waktuAmbil: waktu,
    );

    expect(foto.pathTampil, '/cache/foto.jpg');

    final diperbarui = foto.copyWith(
      pathPermanen: '/docs/dokumentasi_lapangan/foto_100.jpg',
      keterangan: 'Catatan baru',
    );
    expect(diperbarui.pathTampil, '/docs/dokumentasi_lapangan/foto_100.jpg');
    expect(diperbarui.keterangan, 'Catatan baru');

    final json = diperbarui.toJson();
    final hasil = FotoDokumentasi.fromJson(json);
    expect(hasil.id, diperbarui.id);
    expect(hasil.pathFoto, diperbarui.pathFoto);
    expect(hasil.pathPermanen, diperbarui.pathPermanen);
    expect(hasil.judul, diperbarui.judul);
    expect(hasil.keterangan, diperbarui.keterangan);
    expect(hasil.waktuAmbil, diperbarui.waktuAmbil);
  });

  test('util formatUkuran, formatTanggal, dan namaBerkas bekerja benar', () {
    expect(formatUkuran(512), '512 B');
    expect(formatUkuran(2048), '2.0 KB');
    expect(formatUkuran(2 * 1024 * 1024), '2.00 MB');
    expect(formatTanggal(DateTime(2026, 12, 5, 8, 9)), '05/12/2026 08:09');
    expect(namaBerkas('/a/b/foto_1.jpg'), 'foto_1.jpg');
  });

  test(
    'provider menyimpan foto permanen, memperbarui keterangan, memuat ulang, dan menghapus',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('dl_prov_test_');
      final cacheDir = await Directory.systemTemp.createTemp('dl_cache_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
        if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
      });

      final sumber = File('${cacheDir.path}/sample.jpg');
      await sumber.writeAsBytes(List<int>.filled(128, 42));

      final service = _FakePenyimpananService(tempDir);
      final provider = DokumentasiProvider(penyimpananService: service);
      addTearDown(provider.dispose);

      final berhasil = await provider.tambahFotoDariCache(
        sumber.path,
        judul: 'Foto Uji',
        keterangan: 'Lokasi A',
      );
      expect(berhasil, isTrue);
      expect(provider.daftarFoto.length, 1);

      final foto = provider.daftarFoto.single;
      expect(foto.pathPermanen, isNotNull);
      expect(await File(foto.pathPermanen!).exists(), isTrue);

      await provider.perbaruiKeterangan(foto.id, 'Lokasi B');
      expect(provider.daftarFoto.single.keterangan, 'Lokasi B');

      // Muat ulang dari JSON
      final providerBaru = DokumentasiProvider(penyimpananService: service);
      addTearDown(providerBaru.dispose);
      await providerBaru.muatDariPenyimpanan();
      expect(providerBaru.daftarFoto.length, 1);
      expect(providerBaru.daftarFoto.single.keterangan, 'Lokasi B');

      // Hapus berkas beserta metadata
      await providerBaru.hapusFoto(foto.id);
      expect(providerBaru.daftarFoto, isEmpty);
      expect(await File(foto.pathPermanen!).exists(), isFalse);
    },
  );

  testWidgets('DetailFotoScreen menampilkan judul, keterangan, dan path', (
    tester,
  ) async {
    final foto = FotoDokumentasi(
      id: '1',
      pathFoto: '/cache/foto.jpg',
      pathPermanen: '/docs/dokumentasi_lapangan/foto_1.jpg',
      judul: 'Foto Detail',
      keterangan: 'Keterangan detail',
      waktuAmbil: DateTime(2026, 12, 24, 9, 15),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DetailFotoScreen(foto: foto, pathFoto: foto.pathTampil),
      ),
    );

    expect(find.text('Foto Detail'), findsOneWidget);
    expect(find.text('Keterangan detail'), findsOneWidget);
    expect(find.text('Diambil: 24/12/2026 09:15'), findsOneWidget);
    expect(
      find.text('Path: /docs/dokumentasi_lapangan/foto_1.jpg'),
      findsOneWidget,
    );
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Ekspor ke Galeri'), findsOneWidget);
  });

  test('eksporKeGaleriPublik menolak foto tanpa pathPermanen', () async {
    final provider = DokumentasiProvider(
      penyimpananService: _InMemoryPenyimpananService(),
    );
    addTearDown(provider.dispose);

    final fotoCache = FotoDokumentasi(
      id: '1',
      pathFoto: '/cache/foto.jpg',
      judul: 'Cache Only',
      waktuAmbil: DateTime(2026, 12, 24),
    );
    final berhasil = await provider.eksporKeGaleriPublik(fotoCache);
    expect(berhasil, isFalse);
    expect(provider.pesanError, contains('permanen'));
  });

  testWidgets(
    'DaftarBerkasScreen memfilter nama berkas secara real-time dan case-insensitive',
    (tester) async {
      final tempDir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('dl_search_test_'),
      );
      final dirPath = tempDir!.path.replaceAll('\\', '/');
      final fileA = File('$dirPath/foto_jembatan.jpg');
      final fileB = File('$dirPath/catatan_dokumentasi.json');
      await tester.runAsync(() async {
        await fileA.writeAsBytes(List<int>.filled(50, 1));
        await fileB.writeAsString('[]');
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
      });

      final provider = DokumentasiProvider(
        penyimpananService: _InMemoryPenyimpananService(
          berkasList: [fileA, fileB],
        ),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: DaftarBerkasScreen()),
        ),
      );
      for (
        var i = 0;
        i < 20 && find.text(namaBerkas(fileA.path)).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }

      expect(find.text(namaBerkas(fileA.path)), findsOneWidget);
      expect(find.text(namaBerkas(fileB.path)), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'JEMBATAN');
      await tester.pump();
      expect(find.text(namaBerkas(fileA.path)), findsOneWidget);
      expect(find.text(namaBerkas(fileB.path)), findsNothing);

      await tester.enterText(find.byType(TextField), 'tidakada');
      await tester.pump();
      expect(find.text('Tidak ada berkas yang cocok.'), findsOneWidget);
    },
  );

  testWidgets(
    'DaftarBerkasScreen mengurutkan berkas berdasarkan ukuran tanpa memuat ulang',
    (tester) async {
      final tempDir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('dl_sort_test_'),
      );
      final dirPath = tempDir!.path.replaceAll('\\', '/');
      final kecil = File('$dirPath/kecil.jpg');
      final besar = File('$dirPath/besar.jpg');
      await tester.runAsync(() async {
        await kecil.writeAsBytes(List<int>.filled(10, 1));
        await besar.writeAsBytes(List<int>.filled(500, 2));
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
      });

      final provider = DokumentasiProvider(
        penyimpananService: _InMemoryPenyimpananService(
          berkasList: [kecil, besar],
        ),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: DaftarBerkasScreen()),
        ),
      );
      for (var i = 0; i < 20 && find.text('kecil.jpg').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }

      await tester.tap(find.byTooltip('Urutkan berkas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ukuran terbesar'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('besar.jpg')).dy,
        lessThan(tester.getTopLeft(find.text('kecil.jpg')).dy),
      );

      await tester.tap(find.byTooltip('Urutkan berkas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ukuran terkecil'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('kecil.jpg')).dy,
        lessThan(tester.getTopLeft(find.text('besar.jpg')).dy),
      );
    },
  );

  test(
    'tambahFotoDariCache mencatat informasi ukuran dan parameter kompresi',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('dl_comp_test_');
      final cacheDir = await Directory.systemTemp.createTemp('dl_comp_src_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
        if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
      });

      final sumber = File('${cacheDir.path}/terkompresi.jpg');
      await sumber.writeAsBytes(List<int>.filled(2048, 7));

      final provider = DokumentasiProvider(
        penyimpananService: _FakePenyimpananService(tempDir),
      );
      addTearDown(provider.dispose);

      final berhasil = await provider.tambahFotoDariCache(sumber.path);
      expect(berhasil, isTrue);
      expect(provider.infoKompresi, isNotNull);
      expect(provider.infoKompresi, contains('2.0 KB'));
      expect(provider.infoKompresi, contains('1280px'));
      expect(provider.infoKompresi, contains('75%'));
    },
  );

  test(
    'backupCatatanJson dan pulihkanCatatanJson menyaring berkas foto yang hilang',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('dl_bkp_test_');
      final cacheDir = await Directory.systemTemp.createTemp('dl_bkp_src_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
        if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
      });

      final service = _FakePenyimpananService(tempDir);
      final provider = DokumentasiProvider(penyimpananService: service);
      addTearDown(provider.dispose);

      // Tambah 2 foto (simpan sumber berbeda agar id tidak bentrok).
      final src1 = File('${cacheDir.path}/satu.jpg');
      await src1.writeAsBytes(List<int>.filled(64, 1));
      await provider.tambahFotoDariCache(src1.path, judul: 'Foto Satu');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final src2 = File('${cacheDir.path}/dua.jpg');
      await src2.writeAsBytes(List<int>.filled(64, 2));
      await provider.tambahFotoDariCache(src2.path, judul: 'Foto Dua');

      // Buat backup JSON.
      final pathBackup = await provider.backupCatatanJson();
      expect(pathBackup, isNotNull);
      expect(pathBackup!, contains('catatan_backup_'));
      expect(await File(pathBackup).exists(), isTrue);

      // Hapus fisik foto kedua (simulasi berkas hilang) lalu hapus catatan utama.
      final fotoDuaPath = provider.daftarFoto.first.pathPermanen!;
      await File(fotoDuaPath).delete();
      await File(
        '${tempDir.path}/${PenyimpananService.namaCatatan}',
      ).writeAsString('[]');

      // Pulihkan dari backup: hanya Foto Satu yang tersisa (Foto Dua disaring).
      final berhasil = await provider.pulihkanCatatanJson(pathBackup);
      expect(berhasil, isTrue);
      expect(provider.daftarFoto.length, 1);
      expect(provider.daftarFoto.single.judul, 'Foto Satu');
    },
  );
}
