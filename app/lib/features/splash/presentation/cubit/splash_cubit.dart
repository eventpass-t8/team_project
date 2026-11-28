import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../events/domain/usecases/events_usecases.dart';
import '../../domain/splash_messages.dart';

class SplashState extends Equatable {
  const SplashState({this.message = '', this.eventTitle});

  final String message;

  /// Name of the next event, known only once the user is signed in.
  final String? eventTitle;

  @override
  List<Object?> get props => [message, eventTitle];
}

/// The sentence of the splash. No network: the next event comes from the
/// events list saved on the phone (through the domain use case).
class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required this._getCachedEvents,
    Random? random,
    DateTime Function()? now,
  }) : _random = random ?? Random(),
       _now = now ?? DateTime.now,
       super(const SplashState());

  final GetCachedEvents _getCachedEvents;
  final Random _random;
  final DateTime Function() _now;
  SplashMessages _messages = const SplashMessages(french: false);

  void start({required bool french}) {
    _messages = SplashMessages(french: french);
    rotate();
  }

  /// Next sentence (called every 1.5 s by the page).
  void rotate() {
    if (isClosed) return;
    emit(
      SplashState(
        message: _messages.pick(
          random: _random,
          now: _now(),
          eventTitle: state.eventTitle,
          previous: state.message.isEmpty ? null : state.message,
        ),
        eventTitle: state.eventTitle,
      ),
    );
  }

  /// Only once signed in: the cache may then name the next event.
  Future<void> onAuthenticated() async {
    final cached = await _getCachedEvents();
    if (isClosed || cached == null) return;
    final title = nextEventTitle(cached.events, _now());
    if (title != null) {
      emit(SplashState(message: state.message, eventTitle: title));
    }
  }
}
