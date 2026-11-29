import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/config/app_config.dart';
import 'package:kayutangan_heritage/core/localization/app_language.dart';
import 'package:kayutangan_heritage/core/services/map_tiles.dart';
import 'package:kayutangan_heritage/core/services/notification_payload.dart';
import 'package:kayutangan_heritage/core/utils/file_validator.dart';
import 'package:kayutangan_heritage/core/utils/formatters.dart';
import 'package:kayutangan_heritage/core/utils/validators.dart';

void main() {
  setUp(() => AppLanguage.currentLocale.value = 'id');

  group('Validators', () {
    test('email and phone', () {
      expect(Validators.email('nina@example.com'), isNull);
      expect(Validators.email('nina@'), isNotNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.phone('0812-3456-7890'), isNull);
      expect(Validators.phone('12ab'), isNotNull);
      expect(Validators.phone('', isRequired: false), isNull);
      expect(Validators.emailOrPhone('081234567890'), isNull);
      expect(Validators.emailOrPhone('nina@example'), isNotNull);
    });

    test('passwords', () {
      expect(Validators.newPassword('abc'), isNotNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
      expect(Validators.newPassword('abcdefg1'), isNull);
      expect(Validators.confirmPassword('x', 'y'), isNotNull);
      expect(Validators.confirmPassword('same1234', 'same1234'), isNull);
    });

    test('messages follow the active language', () {
      AppLanguage.currentLocale.value = 'en';
      expect(Validators.email('bad'), 'Invalid email format');
    });
  });

  group('Formatters', () {
    test('currency, date and time', () {
      expect(Formatters.currency(15000), 'Rp 15.000');
      expect(Formatters.currency(1250000), 'Rp 1.250.000');
      expect(Formatters.date(DateTime(2026, 9, 9)), '9 September 2026');
      expect(Formatters.shortDate(DateTime(2026, 10, 25)), '25 Okt 2026');
      expect(Formatters.apiDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(Formatters.time('10:35'), '10.35');
      expect(Formatters.distance(850), '850 m');
      expect(Formatters.distance(1250), '1,3 km');
    });

    test('relative time', () {
      final now = DateTime(2026, 11, 27, 12);
      expect(Formatters.relative(now, now: now), 'Baru saja');
      expect(
        Formatters.relative(now.subtract(const Duration(days: 2)), now: now),
        '2 hari lalu',
      );
    });
  });

  test('file validator checks format and size', () {
    expect(
      FileValidator.validateImage(path: '/a/photo.JPG', sizeBytes: 1024),
      isNull,
    );
    expect(
      FileValidator.validateImage(path: '/a/photo.gif', sizeBytes: 1024),
      FileValidationError.unsupportedFormat,
    );
    expect(
      FileValidator.validateImage(
        path: '/a/photo.png',
        sizeBytes: FileValidator.maxImageBytes + 1,
      ),
      FileValidationError.tooLarge,
    );
    expect(
      FileValidator.validateImage(path: '/a/photo.png', sizeBytes: 0),
      FileValidationError.emptyFile,
    );
  });

  test('notification payload is parsed and sanitised', () {
    final ticket = NotificationPayload.fromMessage(
      data: {'type': 'ticket', 'target_id': 'KH-12345678'},
    );
    expect(ticket.type, NotificationType.ticket);
    expect(ticket.targetId, 'KH-12345678');

    final malicious = NotificationPayload.fromMessage(
      data: {'type': 'place', 'target_id': '../admin?x=1'},
    );
    expect(malicious.targetId, isNull);

    final unknown = NotificationPayload.fromMessage(data: {'type': 'promo'});
    expect(unknown.type, NotificationType.general);
  });

  test('config resolves data source safely; maps always use free OSM tiles', () {
    const base = AppConfig(
      apiBaseUrl: '',
      useMockData: false,
      enablePushNotification: false,
      mockAdminEmail: '',
      requestTimeout: Duration(seconds: 5),
    );
    // Tanpa base URL tetap memakai mock walau USE_MOCK_DATA=false.
    expect(base.dataSource, DataSourceMode.mock);
    expect(MapTiles.tileUrl, startsWith('https://tile.openstreetmap.org/'));
    expect(MapTiles.tileUrl, isNot(contains('google')));

    const api = AppConfig(
      apiBaseUrl: 'http://10.0.2.2:3000/api',
      useMockData: false,
      enablePushNotification: false,
      mockAdminEmail: '',
      requestTimeout: Duration(seconds: 5),
    );
    expect(api.dataSource, DataSourceMode.api);
  });
}
