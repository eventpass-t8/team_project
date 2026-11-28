import 'package:eventpass/features/tickets/data/datasources/ticket_qr_local_data_source.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;
  late Map<String, String> stored;
  late TicketQrLocalDataSource source;

  setUp(() {
    storage = MockSecureStorage();
    stored = {};
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      stored[call.namedArguments[#key] as String] =
          call.namedArguments[#value] as String;
    });
    when(
      () => storage.read(key: any(named: 'key')),
    ).thenAnswer((call) async => stored[call.namedArguments[#key] as String]);
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((call) async {
      stored.remove(call.namedArguments[#key] as String);
    });
    source = TicketQrLocalDataSource(storage);
  });

  test('a saved code is read back, per ticket', () async {
    final savedAt = DateTime.utc(2026, 12, 1, 17, 30);
    await source.save('t1', 'jwt-1', savedAt);
    await source.save('t2', 'jwt-2', savedAt);

    final read = await source.read('t1');

    expect(read?.token, 'jwt-1');
    expect(read?.savedAt.toUtc(), savedAt);
    expect(stored.keys, containsAll(['tickets.qr.v1.t1', 'tickets.qr.v1.t2']));
  });

  test('nothing saved: null', () async {
    expect(await source.read('t1'), isNull);
  });

  test('delete forgets only that ticket', () async {
    final savedAt = DateTime.utc(2026, 12, 1);
    await source.save('t1', 'jwt-1', savedAt);
    await source.save('t2', 'jwt-2', savedAt);

    await source.delete('t1');

    expect(await source.read('t1'), isNull);
    expect((await source.read('t2'))?.token, 'jwt-2');
  });

  test('a corrupt value throws (the repository treats it as nothing)', () {
    stored['tickets.qr.v1.t1'] = 'not json';

    expect(source.read('t1'), throwsFormatException);
  });
}
