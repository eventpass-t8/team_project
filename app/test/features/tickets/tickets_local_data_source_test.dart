import 'package:eventpass/features/tickets/data/datasources/tickets_local_data_source.dart';
import 'package:eventpass/features/tickets/data/models/ticket_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../events/events_fixtures.dart';
import 'tickets_fixtures.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockSecureStorage storage;
  late Map<String, String> stored;
  late TicketsLocalDataSource source;
  final savedAt = DateTime.utc(2026, 12, 1, 17);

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
    source = TicketsLocalDataSource(storage);
  });

  test('tickets are read back with their event (round trip)', () async {
    final ticket = TicketModel.fromJson(
      ticketJson('t1', eventId: 'e1')..['event'] = eventJson('e1'),
    );

    await source.save('user-1', [ticket], savedAt);
    final read = await source.read('user-1');

    expect(read?.tickets.single, ticket);
    expect(read?.tickets.single.event?.id, 'e1');
    expect(read?.savedAt.toUtc(), savedAt);
  });

  test('one copy per user: another account sees nothing', () async {
    await source.save('user-1', [
      TicketModel.fromJson(ticketJson('t1')),
    ], savedAt);

    expect(await source.read('user-2'), isNull);
    expect(stored.keys, ['tickets.mine.v1.user-1']);
  });

  test('a corrupt value throws (the repository treats it as nothing)', () {
    stored['tickets.mine.v1.user-1'] = '{"broken"';

    expect(source.read('user-1'), throwsFormatException);
  });
}
