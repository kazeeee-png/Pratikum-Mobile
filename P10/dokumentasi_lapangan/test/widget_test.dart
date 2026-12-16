import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:dokumentasi_lapangan/main.dart';
import 'package:dokumentasi_lapangan/models/foto_dokumentasi.dart';
import 'package:dokumentasi_lapangan/providers/dokumentasi_provider.dart';
import 'package:dokumentasi_lapangan/screens/detail_foto_screen.dart';
import 'package:dokumentasi_lapangan/screens/galeri_screen.dart';

void main() {
  testWidgets('menampilkan galeri kosong', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Dokumentasi Lapangan'), findsOneWidget);
    expect(find.text('Belum ada foto dokumentasi'), findsOneWidget);
  });

  test('mengubah judul dan menghapus beberapa foto', () {
    final provider = DokumentasiProvider();
    final fotoPertama = FotoDokumentasi(
      id: '1',
      pathFoto: 'foto-1.jpg',
      judul: 'Judul awal',
      waktuAmbil: DateTime(2026, 12, 16),
    );
    final fotoKedua = FotoDokumentasi(
      id: '2',
      pathFoto: 'foto-2.jpg',
      judul: 'Foto kedua',
      waktuAmbil: DateTime(2026, 12, 17),
    );
    provider
      ..tambahFoto(fotoPertama)
      ..tambahFoto(fotoKedua);

    provider.ubahJudul('1', 'Judul baru');
    expect(provider.daftarFoto.last.judul, 'Judul baru');

    provider.hapusBanyak({'1', '2'});
    expect(provider.daftarFoto, isEmpty);
    provider.dispose();
  });

  testWidgets('long press memilih foto dan membuka menu ubah judul', (
    tester,
  ) async {
    final provider = DokumentasiProvider()
      ..tambahFoto(
        FotoDokumentasi(
          id: '1',
          pathFoto: 'foto.jpg',
          judul: 'Judul awal',
          waktuAmbil: DateTime(2026, 12, 16),
        ),
      );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: GaleriScreen()),
      ),
    );
    await tester.longPress(find.text('Judul awal'));
    await tester.pumpAndSettle();

    expect(find.text('1 dipilih'), findsOneWidget);
    expect(find.text('Ubah Judul'), findsOneWidget);

    await tester.tap(find.text('Ubah Judul'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Judul baru',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(provider.daftarFoto.single.judul, 'Judul baru');
    expect(find.text('Judul baru'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pilihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(provider.daftarFoto, isEmpty);
    expect(find.text('Belum ada foto dokumentasi'), findsOneWidget);
  });

  testWidgets('pencarian dan pengurutan mengubah hasil galeri', (tester) async {
    final provider = DokumentasiProvider()
      ..tambahFoto(
        FotoDokumentasi(
          id: 'alpha',
          pathFoto: 'alpha.jpg',
          judul: 'Alpha',
          waktuAmbil: DateTime(2026, 12, 16),
        ),
      )
      ..tambahFoto(
        FotoDokumentasi(
          id: 'zulu',
          pathFoto: 'zulu.jpg',
          judul: 'Zulu',
          waktuAmbil: DateTime(2026, 12, 17),
        ),
      );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: GaleriScreen()),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Zulu')).dx,
      lessThan(tester.getTopLeft(find.text('Alpha')).dx),
    );

    await tester.tap(find.text('Terbaru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Judul A–Z'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Alpha')).dx,
      lessThan(tester.getTopLeft(find.text('Zulu')).dx),
    );

    await tester.enterText(find.byType(TextField), 'Zulu');
    await tester.pumpAndSettle();
    expect(find.text('Zulu'), findsNWidgets(2));
    expect(find.text('Alpha'), findsNothing);
  });

  testWidgets('watermark detail dapat disembunyikan dan ditampilkan', (
    tester,
  ) async {
    final provider = DokumentasiProvider();
    final foto = FotoDokumentasi(
      id: '1',
      pathFoto: 'foto.jpg',
      judul: 'Foto detail',
      waktuAmbil: DateTime(2026, 12, 16, 10, 30),
    );
    provider.tambahFoto(foto);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('16-12-2026 10:30'), findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan watermark'));
    await tester.pumpAndSettle();
    expect(find.text('16-12-2026 10:30'), findsNothing);
    await tester.tap(find.byTooltip('Tampilkan watermark'));
    await tester.pumpAndSettle();
    expect(find.text('16-12-2026 10:30'), findsOneWidget);
  });
}
