import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobfinder_mobile_707012400052/config/api_config.dart';
import 'package:jobfinder_mobile_707012400052/cubits/lamaran_cubit.dart';
import 'package:jobfinder_mobile_707012400052/models/lamaran.dart';
import 'package:jobfinder_mobile_707012400052/models/lowongan.dart';
import 'package:jobfinder_mobile_707012400052/models/user.dart';
import 'package:jobfinder_mobile_707012400052/services/api_service.dart';
import 'package:jobfinder_mobile_707012400052/services/local_db.dart';
import 'package:jobfinder_mobile_707012400052/widgets/lowongan_card.dart';

class _FakeLocalDb extends LocalDb {
  String? fakeToken;

  _FakeLocalDb({this.fakeToken});

  @override
  Future<String?> getToken() async => fakeToken;
}

void main() {
  group('Models serialization', () {
    test('User fromJson/toJson/fromMap/toMap', () {
      final user = User.fromJson({
        'id': '7',
        'name': 'Admin Disnaker',
        'email': 'admin@jobfinder.test',
        'role': 'admin',
      });
      expect(user.id, 7);
      expect(user.isAdmin, isTrue);
      expect(User.fromMap(user.toMap()).email, 'admin@jobfinder.test');
      expect(user.toJson()['role'], 'admin');
    });

    test('Lowongan parses numeric string/decimal gaji and maps cleanly', () {
      final l = Lowongan.fromJson({
        'id': 3,
        'posisi': 'Barista',
        'perusahaan': 'Kopi Pangalengan',
        'lokasi_kerja': 'Pangalengan',
        'deskripsi': 'Full time',
        'gaji': '3800000.00',
        'created_at': '2026-12-06 17:36:00',
      });
      expect(l.gaji, 3800000);
      expect(Lowongan.fromMap(l.toMap()).posisi, 'Barista');
      expect(LowonganCard.formatGaji(l.gaji), 'Rp 3.800.000');
      expect(LowonganCard.formatGaji(null), '-');
    });

    test('Lamaran handles nested relations and SQLite flat mapping', () {
      final lamaran = Lamaran.fromJson({
        'id': 12,
        'user_id': 2,
        'lowongan_id': 5,
        'deskripsi_lamaran': 'Pengalaman 2 tahun',
        'nama_cv': 'cv_andi.pdf',
        'cv_url': '/storage/cv/cv_andi.pdf',
        'lowongan': {'id': 5, 'posisi': 'Web Developer', 'perusahaan': 'CV Kreatif'},
        'user': {'id': 2, 'name': 'Andi Pratama'},
        'created_at': '2026-12-06 17:36:00',
      });
      final fromDb = Lamaran.fromMap(lamaran.toMap());
      expect(fromDb.lowongan?.posisi, 'Web Developer');
      expect(fromDb.lowongan?.perusahaan, 'CV Kreatif');
      expect(fromDb.user?.name, 'Andi Pratama');
    });
  });

  group('CV validation & URL resolution', () {
    test('validateCvFile accepts pdf, doc, docx up to 2 MB', () {
      expect(
        LamaranCubit.validateCvFile(fileName: 'cv.pdf', sizeBytes: 1024),
        isNull,
      );
      expect(
        LamaranCubit.validateCvFile(fileName: 'CV.DOCX', sizeBytes: 2 * 1024 * 1024),
        isNull,
      );
      expect(
        LamaranCubit.validateCvFile(fileName: 'resume.doc', sizeBytes: 500000),
        isNull,
      );
    });

    test('validateCvFile rejects invalid extension and > 2 MB', () {
      expect(
        LamaranCubit.validateCvFile(fileName: 'foto.jpg', sizeBytes: 1024),
        isNotNull,
      );
      expect(
        LamaranCubit.validateCvFile(
          fileName: 'cv_besar.pdf',
          sizeBytes: 2 * 1024 * 1024 + 1,
        ),
        isNotNull,
      );
    });

    test('ApiConfig.resolveUrl resolves relative and localhost URLs', () {
      expect(
        ApiConfig.resolveUrl('/storage/cv/test.pdf'),
        'http://10.0.2.2:8000/storage/cv/test.pdf',
      );
      expect(
        ApiConfig.resolveUrl('http://localhost:8000/storage/cv/a.pdf'),
        'http://10.0.2.2:8000/storage/cv/a.pdf',
      );
      expect(ApiConfig.isAllowedCvUri(Uri.tryParse('https://example.com/cv.pdf')), isTrue);
      expect(ApiConfig.isAllowedCvUri(Uri.tryParse('http://10.0.2.2:8000/cv.pdf')), isTrue);
      expect(ApiConfig.isAllowedCvUri(Uri.tryParse('file:///etc/passwd')), isFalse);
      expect(ApiConfig.isAllowedCvUri(Uri.tryParse('javascript:alert(1)')), isFalse);
      expect(ApiConfig.isAllowedCvUri(null), isFalse);
    });
  });

  group('ApiService HTTP handling', () {
    test('login accepts both token and access_token response keys', () async {
      for (final key in ['token', 'access_token']) {
        final api = ApiService(
          localDb: _FakeLocalDb(),
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                key: 'sanctum-token-123',
                'user': {
                  'id': 1,
                  'name': 'Admin JobFinder',
                  'email': 'admin@jobfinder.test',
                  'role': 'admin',
                },
              }),
              200,
            ),
          ),
        );
        final res = await api.login(
          email: 'admin@jobfinder.test',
          password: 'password123',
        );
        expect(res.data.token, 'sanctum-token-123');
        expect(res.data.user.isAdmin, isTrue);
      }
    });

    test('sends Accept and Bearer token headers and handles 200 list', () async {
      http.Request? captured;
      final client = MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'user_id': 2,
                'lowongan_id': 3,
                'deskripsi_lamaran': 'Siap kerja',
                'created_at': '2026-12-06',
              }
            ]
          }),
          200,
        );
      });

      final api = ApiService(
        localDb: _FakeLocalDb(fakeToken: 'secret-token'),
        client: client,
      );
      final res = await api.getLamaran();
      expect(res.data.length, 1);
      expect(captured?.headers['Accept'], 'application/json');
      expect(captured?.headers['Authorization'], 'Bearer secret-token');
    });

    test('maps 401, 403, 404, 409, 422, and timeout cleanly', () async {
      Future<void> expectCode(int code, String body) async {
        final api = ApiService(
          localDb: _FakeLocalDb(fakeToken: 't'),
          client: MockClient((_) async => http.Response(body, code)),
        );
        await expectLater(
          api.getMe(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', code),
          ),
        );
      }

      await expectCode(401, jsonEncode({'message': 'Unauthenticated'}));
      await expectCode(403, jsonEncode({'message': 'Forbidden'}));
      await expectCode(404, jsonEncode({'message': 'Not Found'}));
      await expectCode(409, jsonEncode({'message': 'Email sudah terdaftar'}));

      final api422 = ApiService(
        localDb: _FakeLocalDb(),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'message': 'Validation failed',
              'errors': {
                'email': ['Email wajib valid.'],
              },
            }),
            422,
          ),
        ),
      );
      await expectLater(
        api422.register(
          name: 'A',
          email: 'bad',
          password: '1',
          passwordConfirmation: '2',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isValidation, 'isValidation', isTrue)
              .having((e) => e.message, 'message', contains('Email wajib valid.')),
        ),
      );

      final apiTimeout = ApiService(
        localDb: _FakeLocalDb(),
        client: MockClient((_) async => throw TimeoutException('timeout')),
      );
      await expectLater(
        apiTimeout.getLowongan(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isTimeout, 'isTimeout', isTrue)
              .having((e) => e.message, 'message', 'Gagal terhubung ke server'),
        ),
      );
    });

    test('updateLamaran sends POST multipart with _method=PATCH', () async {
      http.BaseRequest? sent;
      final client = MockClient.streaming((req, body) async {
        sent = req;
        await body.drain<void>();
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'data': {
                  'id': 9,
                  'user_id': 2,
                  'lowongan_id': 5,
                  'deskripsi_lamaran': 'Updated',
                  'nama_cv': 'baru.pdf',
                  'created_at': '2026-12-06',
                }
              }),
            ),
          ),
          200,
        );
      });

      final api = ApiService(
        localDb: _FakeLocalDb(fakeToken: 'tok'),
        client: client,
      );
      final res = await api.updateLamaran(
        id: 9,
        lowonganId: 5,
        deskripsiLamaran: 'Updated',
        cvBytes: Uint8List.fromList([1, 2, 3]),
        cvName: 'baru.pdf',
      );
      expect(res.data.id, 9);
      expect(sent?.method, 'POST');
      expect((sent as http.MultipartRequest).fields['_method'], 'PATCH');
      expect((sent as http.MultipartRequest).files.first.field, 'cv');
    });
  });
}
