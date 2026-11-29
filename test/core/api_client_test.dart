import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kayutangan_heritage/core/error/app_exception.dart';
import 'package:kayutangan_heritage/core/error/error_mapper.dart';
import 'package:kayutangan_heritage/core/network/api_client.dart';
import 'package:kayutangan_heritage/core/network/interceptors/auth_interceptor.dart';
import 'package:kayutangan_heritage/core/storage/secure_storage.dart';
import 'package:kayutangan_heritage/core/storage/token_storage.dart';
import 'package:kayutangan_heritage/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:kayutangan_heritage/features/ticket/data/models/ticket_model.dart';
import 'package:kayutangan_heritage/features/ticket/domain/entities/ticket.dart';
import 'package:kayutangan_heritage/features/ticket/domain/entities/order.dart';

void main() {
  late TokenStorage tokenStorage;

  setUp(() => tokenStorage = TokenStorage(InMemorySecureStorage()));

  ApiClient clientWith(
    MockClientHandler handler, {
    FutureOr<void> Function()? onUnauthorized,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return ApiClient(
      baseUrl: 'http://localhost:3000/api/',
      httpClient: MockClient(handler),
      timeout: timeout,
      interceptors: [
        AuthInterceptor(
          tokenStorage: tokenStorage,
          onUnauthorized: onUnauthorized,
        ),
      ],
    );
  }

  test('builds URLs, sends JSON and attaches bearer token', () async {
    await tokenStorage.saveAccessToken('secret-token');
    late http.Request captured;
    final client = clientWith((request) async {
      captured = request;
      return http.Response('{"success":true}', 200);
    });

    final result = await client.post('/auth/login', body: {'email': 'a@b.co'});

    expect(captured.url.toString(), 'http://localhost:3000/api/auth/login');
    expect(captured.headers['Authorization'], 'Bearer secret-token');
    expect(captured.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(captured.body), {'email': 'a@b.co'});
    expect(result, {'success': true});
  });

  test('maps HTTP status codes to typed exceptions', () async {
    var unauthorizedCalls = 0;
    final responses = <int, String>{
      400: '{"message":"Email sudah terdaftar!"}',
      401: '{"message":"Password salah!"}',
      404: '{}',
      500: '{"error":"ER_NO_SUCH_TABLE: secret sql detail"}',
    };
    for (final entry in responses.entries) {
      final client = clientWith(
        (_) async => http.Response(entry.value, entry.key),
        onUnauthorized: () => unauthorizedCalls++,
      );
      try {
        await client.get('/x');
        fail('Expected exception for ${entry.key}');
      } on AppException catch (error) {
        switch (entry.key) {
          case 400:
            expect(error, isA<ValidationException>());
            expect(ErrorMapper.toMessage(error), 'Email sudah terdaftar!');
          case 401:
            expect(error, isA<UnauthorizedException>());
          case 404:
            expect(error, isA<NotFoundException>());
          case 500:
            expect(error, isA<ServerException>());
            // Detail internal server tidak boleh bocor ke pengguna.
            expect(ErrorMapper.toMessage(error), isNot(contains('sql')));
        }
      }
    }
    expect(unauthorizedCalls, 1);
  });

  test('maps connection failures, timeouts and invalid JSON', () async {
    final offline = clientWith((_) async => throw http.ClientException('down'));
    await expectLater(offline.get('/x'), throwsA(isA<NetworkException>()));

    final slow = clientWith(
      (_) => Future.delayed(
        const Duration(milliseconds: 200),
        () => http.Response('{}', 200),
      ),
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(slow.get('/x'), throwsA(isA<RequestTimeoutException>()));

    final broken = clientWith((_) async => http.Response('<html>', 200));
    await expectLater(broken.get('/x'), throwsA(isA<ParsingException>()));
  });

  test('auth remote data source follows the backend contract', () async {
    late Map<String, dynamic> body;
    final client = clientWith((request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Login berhasil',
          'data': {
            'token': 'jwt-token',
            'token_type': 'Bearer',
            'expires_in': 86400,
            'user': {
              'id': 7,
              'nama_lengkap': 'Nina',
              'email': 'nina@example.com',
              'nomor_telepon': '081234567890',
              'role': 'pengunjung',
            },
          },
        }),
        200,
      );
    });

    final session = await AuthRemoteDataSource(client)
        .login(identifier: 'nina@example.com', password: 'rahasia123');

    expect(body, {'identifier': 'nina@example.com', 'kata_sandi': 'rahasia123'});
    expect(session.user.id, '7');
    expect(session.user.name, 'Nina');
    expect(session.user.phone, '081234567890');
    expect(session.user.isAdmin, isFalse);
    expect(session.accessToken, 'jwt-token');
  });

  test('ticket model memetakan status pesanan, pembayaran & penggunaan tiket', () {
    expect(TicketModel.orderStatus('MENUNGGU_PEMBAYARAN'), OrderStatus.awaitingPayment);
    expect(TicketModel.orderStatus('DIBAYAR'), OrderStatus.paid);
    expect(TicketModel.orderStatus('GAGAL'), OrderStatus.failed);
    expect(TicketModel.orderStatus('DIBATALKAN'), OrderStatus.cancelled);
    expect(TicketModel.orderStatus('KEDALUWARSA'), OrderStatus.expired);
    expect(() => TicketModel.orderStatus('Berhasil'), throwsA(isA<ParsingException>()));
    expect(TicketModel.paymentState('SUCCESS'), PaymentState.success);
    expect(TicketModel.paymentState('PENDING'), PaymentState.pending);
    expect(TicketModel.usage('CHECKED_IN'), TicketUsage.checkedIn);
    expect(TicketModel.usage('EXPIRED'), TicketUsage.expired);
  });
}
