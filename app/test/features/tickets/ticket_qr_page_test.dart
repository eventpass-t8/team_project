import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket_qr.dart';
import 'package:eventpass/features/tickets/presentation/cubit/ticket_qr_cubit.dart';
import 'package:eventpass/features/tickets/presentation/pages/ticket_qr_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'tickets_fixtures.dart';

class MockTicketQrCubit extends MockCubit<TicketQrState>
    implements TicketQrCubit {}

void main() {
  late MockTicketQrCubit cubit;

  setUp(() => cubit = MockTicketQrCubit());

  Future<void> pump(WidgetTester tester, TicketQrState state) {
    // A tall phone screen: the whole ticket (details, then QR) is visible.
    tester.view.physicalSize = const Size(1170, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<TicketQrCubit>.value(
          value: cubit,
          child: TicketQrPage(
            ticketId: 't1',
            ticket: testTicket('t1'),
            holderName: 'Amara Ouedraogo',
          ),
        ),
      ),
    );
  }

  testWidgets('shows the QR code and the event of the ticket', (tester) async {
    await pump(tester, const TicketQrLoaded(TicketQr(token: 'jwt-1')));

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.bySemanticsLabel('QR code of your ticket'), findsOneWidget);
    expect(find.text(testTicket('t1').event!.title), findsOneWidget);
    expect(find.text('Offline: saved copy'), findsNothing);
  });

  testWidgets('a saved copy says so', (tester) async {
    await pump(
      tester,
      TicketQrLoaded(TicketQr(token: 'jwt-1', savedAt: DateTime(2026, 11, 30))),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Offline: saved copy'), findsOneWidget);
  });

  testWidgets('a waitlisted ticket explains why there is no code', (
    tester,
  ) async {
    await pump(
      tester,
      const TicketQrFailure(
        ApiFailure('Not confirmed', code: ApiErrorCodes.ticketNotConfirmed),
      ),
    );

    expect(find.text('No QR code for this ticket'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('offline without a saved code: Retry reloads', (tester) async {
    when(() => cubit.load('t1')).thenAnswer((_) async {});
    await pump(tester, const TicketQrFailure(NetworkFailure()));

    await tester.tap(find.text('Retry'));

    verify(() => cubit.load('t1')).called(1);
  });

  testWidgets('the ticket shows who holds it and its status, in words', (
    tester,
  ) async {
    await pump(tester, const TicketQrLoaded(TicketQr(token: 'jwt-1')));

    expect(find.text('Amara Ouedraogo'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Location'), findsOneWidget);
  });
}
