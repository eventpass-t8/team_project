import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/theme/app_theme.dart';
import 'package:eventpass/features/auth/domain/entities/user.dart';
import 'package:eventpass/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:eventpass/features/clubs/domain/entities/club.dart';
import 'package:eventpass/features/events/presentation/bloc/events_bloc.dart';
import 'package:eventpass/features/events/presentation/cubit/event_detail_cubit.dart';
import 'package:eventpass/features/events/presentation/pages/event_detail_page.dart';
import 'package:eventpass/features/events/presentation/pages/events_list_page.dart';
import 'package:eventpass/features/settings/domain/entities/theme_preference.dart';
import 'package:eventpass/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket_qr.dart';
import 'package:eventpass/features/tickets/presentation/cubit/registration_cubit.dart';
import 'package:eventpass/features/tickets/presentation/cubit/ticket_qr_cubit.dart';
import 'package:eventpass/features/tickets/presentation/pages/ticket_qr_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../features/events/events_fixtures.dart';
import '../features/tickets/tickets_fixtures.dart';

class MockEventsBloc extends MockBloc<EventsEvent, EventsState>
    implements EventsBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockThemeCubit extends MockCubit<ThemePreference> implements ThemeCubit {}

class MockDetailCubit extends MockCubit<EventDetailState>
    implements EventDetailCubit {}

class MockRegistrationCubit extends MockCubit<RegistrationState>
    implements RegistrationCubit {}

class MockQrCubit extends MockCubit<TicketQrState> implements TicketQrCubit {}

/// A small phone (320 x 640) with the text enlarged to 160 %: any
/// overflow ("RenderFlex overflowed") makes the test fail by itself.
Future<void> pumpSmall(WidgetTester tester, Widget page, {ThemeData? theme}) {
  tester.view.physicalSize = const Size(640, 1280);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.dark(),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.6),
        ),
        child: page,
      ),
    ),
  );
}

void main() {
  const ada = User(
    id: 'u1',
    name: 'Ada Lovelace Ouedraogo',
    email: 'ada@example.com',
  );
  final longTitle = testEvent(
    'e1',
    title: 'A very long event title that never ends, live at the campus',
  );

  for (final (name, theme) in [
    ('dark', AppTheme.dark()),
    ('light', AppTheme.light()),
  ]) {
    testWidgets('Home fits a small screen with big text ($name)', (
      tester,
    ) async {
      final events = MockEventsBloc();
      final auth = MockAuthBloc();
      final themeCubit = MockThemeCubit();
      when(() => events.state).thenReturn(
        EventsState(status: EventsStatus.success, events: [longTitle]),
      );
      when(() => auth.state).thenReturn(const Authenticated(ada));
      when(() => themeCubit.state).thenReturn(ThemePreference.system);

      await pumpSmall(
        tester,
        MultiBlocProvider(
          providers: [
            BlocProvider<EventsBloc>.value(value: events),
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: EventsListPage(now: () => DateTime.utc(2026, 11, 28)),
        ),
        theme: theme,
      );
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Event details fit a small screen with big text', (tester) async {
    final detail = MockDetailCubit();
    final registration = MockRegistrationCubit();
    when(() => detail.state).thenReturn(
      EventDetailLoaded(
        event: longTitle,
        club: const Club(
          id: 'club-1',
          name: 'Music Club',
          description: '',
          status: 'active',
          myRole: 'organizer',
        ),
      ),
    );
    when(() => registration.state).thenReturn(const RegistrationIdle());

    await pumpSmall(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider<EventDetailCubit>.value(value: detail),
          BlocProvider<RegistrationCubit>.value(value: registration),
        ],
        child: const EventDetailPage(eventId: 'e1'),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('The ticket fits a small screen with big text', (tester) async {
    final qr = MockQrCubit();
    when(
      () => qr.state,
    ).thenReturn(const TicketQrLoaded(TicketQr(token: 'jwt-1')));

    await pumpSmall(
      tester,
      BlocProvider<TicketQrCubit>.value(
        value: qr,
        child: TicketQrPage(
          ticketId: 't1',
          ticket: testTicket('t1'),
          holderName: ada.name,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });
}
