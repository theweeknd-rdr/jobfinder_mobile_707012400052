import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobfinder_mobile_707012400052/cubits/connectivity_cubit.dart';
import 'package:jobfinder_mobile_707012400052/cubits/lowongan_cubit.dart';
import 'package:jobfinder_mobile_707012400052/models/lamaran.dart';
import 'package:jobfinder_mobile_707012400052/models/lowongan.dart';
import 'package:jobfinder_mobile_707012400052/models/user.dart';
import 'package:jobfinder_mobile_707012400052/pages/lowongan_form_page.dart';
import 'package:jobfinder_mobile_707012400052/services/api_service.dart';
import 'package:jobfinder_mobile_707012400052/services/local_db.dart';
import 'package:jobfinder_mobile_707012400052/widgets/connectivity_banner.dart';
import 'package:jobfinder_mobile_707012400052/widgets/error_server_widget.dart';
import 'package:jobfinder_mobile_707012400052/widgets/lamaran_card.dart';
import 'package:jobfinder_mobile_707012400052/widgets/lowongan_card.dart';

class _TestConnectivityCubit extends ConnectivityCubit {
  _TestConnectivityCubit({required bool isOnline})
      : super(localDb: LocalDb()) {
    emit(ConnectivityState(isOnline: isOnline));
  }
}

void main() {
  testWidgets('LowonganCard displays formatted gaji and handles tap',
      (tester) async {
    var tapped = false;
    final item = Lowongan(
      id: 1,
      posisi: 'Flutter Developer',
      perusahaan: 'PT Soreang Digital',
      lokasiKerja: 'Soreang',
      gaji: 5500000,
      createdAt: '2026-12-06 10:00:00',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LowonganCard(
            lowongan: item,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Flutter Developer'), findsOneWidget);
    expect(find.text('PT Soreang Digital'), findsOneWidget);
    expect(find.text('Gaji: Rp 5.500.000'), findsOneWidget);

    await tester.tap(find.byType(LowonganCard));
    expect(tapped, isTrue);
  });

  testWidgets('LamaranCard shows applicant name only for admin', (tester) async {
    var cvOpened = false;
    final lamaran = Lamaran(
      id: 10,
      userId: 2,
      lowonganId: 1,
      deskripsiLamaran: 'Berpengalaman membangun aplikasi mobile.',
      namaCv: 'cv_budi.pdf',
      cvUrl: '/storage/cv/cv_budi.pdf',
      lowongan: Lowongan(
        id: 1,
        posisi: 'Staff IT',
        perusahaan: 'Diskominfo Kab. Bandung',
        lokasiKerja: 'Soreang',
        createdAt: '2026-12-06',
      ),
      user: User(
        id: 2,
        name: 'Budi Santoso',
        email: 'budi@test.com',
        role: 'pelamar',
      ),
      createdAt: '2026-12-06T08:30:00Z',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LamaranCard(
            lamaran: lamaran,
            isAdmin: false,
            onOpenCv: () => cvOpened = true,
          ),
        ),
      ),
    );
    expect(find.text('Pelamar: Budi Santoso'), findsNothing);
    expect(find.text('Lihat CV'), findsOneWidget);
    await tester.tap(find.text('Lihat CV'));
    expect(cvOpened, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LamaranCard(
            lamaran: lamaran,
            isAdmin: true,
          ),
        ),
      ),
    );
    expect(find.text('Pelamar: Budi Santoso'), findsOneWidget);
  });

  testWidgets('ErrorServerWidget displays message and triggers retry',
      (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorServerWidget(onRetry: () => retried = true),
        ),
      ),
    );

    expect(find.text('Gagal terhubung ke server'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    expect(retried, isTrue);
  });

  testWidgets('ConnectivityBanner toggles online and offline labels',
      (tester) async {
    final onlineCubit = _TestConnectivityCubit(isOnline: true);
    await tester.pumpWidget(
      BlocProvider<ConnectivityCubit>.value(
        value: onlineCubit,
        child: const MaterialApp(
          home: Scaffold(body: ConnectivityBanner()),
        ),
      ),
    );
    expect(find.text('Online'), findsOneWidget);

    final offlineCubit = _TestConnectivityCubit(isOnline: false);
    await tester.pumpWidget(
      BlocProvider<ConnectivityCubit>.value(
        value: offlineCubit,
        child: const MaterialApp(
          home: Scaffold(body: ConnectivityBanner()),
        ),
      ),
    );
    expect(
      find.text('Mode Offline – menampilkan data tersimpan'),
      findsOneWidget,
    );
    await onlineCubit.close();
    await offlineCubit.close();
  });

  testWidgets('LowonganFormPage validates required fields and gaji input',
      (tester) async {
    final db = LocalDb();
    final conn = _TestConnectivityCubit(isOnline: true);
    final lowonganCubit = LowonganCubit(
      apiService: ApiService(localDb: db),
      localDb: db,
      connectivityCubit: conn,
    );

    await tester.pumpWidget(
      BlocProvider<LowonganCubit>.value(
        value: lowonganCubit,
        child: const MaterialApp(home: LowonganFormPage()),
      ),
    );

    await tester.ensureVisible(find.text('Simpan Lowongan'));
    await tester.tap(find.text('Simpan Lowongan'));
    await tester.pumpAndSettle();

    expect(find.text('Posisi wajib diisi'), findsOneWidget);
    expect(find.text('Perusahaan wajib diisi'), findsOneWidget);
    expect(find.text('Lokasi kerja wajib diisi'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(3), 'abc');
    await tester.ensureVisible(find.text('Simpan Lowongan'));
    await tester.tap(find.text('Simpan Lowongan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gaji harus berupa angka bulat positif'),
      findsOneWidget,
    );

    await lowonganCubit.close();
    await conn.close();
  });
}
