import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/widgets/state_views.dart';
import '../../../events/presentation/widgets/event_card.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/entities/ticket_qr.dart';
import '../cubit/ticket_qr_cubit.dart';

/// The ticket to show at the door: a large QR code that door staff scan
/// (Member 4's scanner), with the event it is for.
class TicketQrPage extends StatelessWidget {
  const TicketQrPage({super.key, required this.ticketId, this.ticket});

  final String ticketId;

  /// The ticket as listed in "My tickets", for the event title and date.
  /// `null` when the page is opened from a link: only the code is shown.
  final Ticket? ticket;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TicketQrCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('My ticket')),
      body: BlocBuilder<TicketQrCubit, TicketQrState>(
        builder: (context, state) => switch (state) {
          TicketQrLoading() => const LoadingView(),
          TicketQrFailure(isNotConfirmed: true) => const EmptyView(
            icon: Icons.qr_code_2,
            title: 'No QR code for this ticket',
            message:
                'Only confirmed tickets have a QR code. A waiting list '
                'ticket gets one as soon as a place is freed.',
          ),
          TicketQrFailure(:final failure) => ErrorView(
            message: failure.message,
            onRetry: () => cubit.load(ticketId),
          ),
          TicketQrLoaded(:final qr) => RefreshIndicator(
            onRefresh: () => cubit.load(ticketId),
            child: _QrContent(qr: qr, ticket: ticket),
          ),
        },
      ),
    );
  }
}

class _QrContent extends StatelessWidget {
  const _QrContent({required this.qr, required this.ticket});

  final TicketQr qr;
  final Ticket? ticket;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = ticket?.event;
    final localizations = MaterialLocalizations.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        if (qr.isSavedCopy)
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: ListTile(
              leading: const Icon(Icons.cloud_off),
              title: const Text('Offline: saved copy'),
              subtitle: Text(
                'Code saved on ${localizations.formatShortDate(qr.savedAt!)}. '
                'It stays valid until the end of the event.',
              ),
            ),
          ),
        if (event != null) ...[
          Text(
            event.title,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '${formatEventDate(context, event.startsAt)} · ${event.location}',
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        Center(
          // Always dark on white, with a quiet zone, even in dark mode:
          // scanners read it best that way.
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: qr.token,
              size: 260,
              backgroundColor: Colors.white,
              semanticsLabel: 'QR code of your ticket',
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Show this code at the entrance. Turn up the screen brightness '
          'if the scan does not work.',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
