import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../events/presentation/widgets/event_image.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/entities/ticket_qr.dart';
import '../cubit/ticket_qr_cubit.dart';
import '../../../../core/widgets/app_icon.dart';

/// The ticket to show at the door: a large QR code that door staff scan
/// (Member 4's scanner), with the event it is for.
class TicketQrPage extends StatelessWidget {
  const TicketQrPage({
    super.key,
    required this.ticketId,
    this.ticket,
    this.holderName,
  });

  final String ticketId;

  /// The signed-in user (shown on the ticket), when known.
  final String? holderName;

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
            icon: AppIcons.qrCode,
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
            child: _QrContent(qr: qr, ticket: ticket, holderName: holderName),
          ),
        },
      ),
    );
  }
}

class _QrContent extends StatelessWidget {
  const _QrContent({
    required this.qr,
    required this.ticket,
    required this.holderName,
  });

  final TicketQr qr;
  final Ticket? ticket;
  final String? holderName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.l),
      children: [
        if (qr.isSavedCopy)
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: ListTile(
              leading: const AppIcon(AppIcons.offline),
              title: const Text('Offline: saved copy'),
              subtitle: Text(
                'Code saved on ${localizations.formatShortDate(qr.savedAt!)}. '
                'It stays valid until the end of the event.',
              ),
            ),
          ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _TicketShape(
              top: _TicketTop(ticket: ticket, holderName: holderName),
              bottom: _TicketQr(token: qr.token),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.l),
        Text(
          'Show this code at the entrance. Turn up the screen brightness '
          'if the scan does not work.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Picture, title and the details of the ticket.
class _TicketTop extends StatelessWidget {
  const _TicketTop({required this.ticket, required this.holderName});

  final Ticket? ticket;
  final String? holderName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = ticket?.event;
    final localizations = MaterialLocalizations.of(context);
    String? time(DateTime? at) => at == null
        ? null
        : localizations.formatTimeOfDay(
            TimeOfDay.fromDateTime(at),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );
    final details = <(String, String)>[
      if (event != null) ('Location', event.location),
      if (holderName case final name? when name.isNotEmpty) ('Name', name),
      if (event != null)
        ('Date', localizations.formatMediumDate(event.startsAt)),
      if (time(event?.startsAt) case final at?) ('Time', at),
      if (ticket != null) ('Status', _status(ticket!)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (event != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: AspectRatio(
              aspectRatio: 16 / 8,
              child: EventImage(event: event),
            ),
          ),
        if (event != null) ...[
          const SizedBox(height: AppSpacing.m),
          Text(event.title, style: theme.textTheme.titleLarge),
        ],
        const SizedBox(height: AppSpacing.m),
        Wrap(
          runSpacing: AppSpacing.m,
          children: [
            for (final (label, value) in details)
              FractionallySizedBox(
                widthFactor: 0.5,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(value, style: theme.textTheme.titleSmall),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// In words (a colour alone is not accessible).
  static String _status(Ticket ticket) => switch (ticket) {
    Ticket(isCheckedIn: true) => 'Checked in',
    Ticket(isConfirmed: true) => 'Confirmed',
    Ticket(isWaitlisted: true) => 'Waiting list',
    _ => 'Cancelled',
  };
}

/// The signed QR: black on white with its quiet zone, in BOTH themes.
class _TicketQr extends StatelessWidget {
  const _TicketQr({required this.token});

  final String token;

  @override
  Widget build(BuildContext context) {
    // Its own accessibility node: read alone, not mixed with the details.
    return Semantics(
      container: true,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.l),
          decoration: BoxDecoration(
            color: AppColors.qrBackground,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: QrImageView(
            data: token,
            size: 240,
            backgroundColor: AppColors.qrBackground,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.qrForeground,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColors.qrForeground,
            ),
            semanticsLabel: 'QR code of your ticket',
          ),
        ),
      ),
    );
  }
}

/// A paper ticket: two round notches on the sides and a dashed tear line
/// between the details and the QR code.
class _TicketShape extends StatelessWidget {
  const _TicketShape({required this.top, required this.bottom});

  final Widget top;
  final Widget bottom;

  static const _notch = 14.0;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final line = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2);
    return Column(
      children: [
        _Part(
          color: surface,
          notchesAtBottom: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.l,
              AppSpacing.l,
              AppSpacing.l,
            ),
            child: top,
          ),
        ),
        Container(
          color: surface,
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: _notch),
          child: CustomPaint(painter: _DashedLine(line)),
        ),
        _Part(
          color: surface,
          notchesAtBottom: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: bottom,
          ),
        ),
      ],
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({
    required this.color,
    required this.notchesAtBottom,
    required this.child,
  });

  final Color color;
  final bool notchesAtBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _NotchClipper(
        radius: _TicketShape._notch,
        atBottom: notchesAtBottom,
      ),
      child: ColoredBox(color: color, child: child),
    );
  }
}

class _NotchClipper extends CustomClipper<Path> {
  const _NotchClipper({required this.radius, required this.atBottom});

  final double radius;
  final bool atBottom;

  @override
  Path getClip(Size size) {
    const corner = Radius.circular(AppRadius.large);
    final card = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Offset.zero & size,
          topLeft: atBottom ? corner : Radius.zero,
          topRight: atBottom ? corner : Radius.zero,
          bottomLeft: atBottom ? Radius.zero : corner,
          bottomRight: atBottom ? Radius.zero : corner,
        ),
      );
    final y = atBottom ? size.height : 0.0;
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: radius))
      ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: radius));
    return Path.combine(PathOperation.difference, card, notches);
  }

  @override
  bool shouldReclip(_NotchClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.atBottom != atBottom;
}

class _DashedLine extends CustomPainter {
  const _DashedLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const dash = 6.0;
    const gap = 5.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine oldDelegate) => oldDelegate.color != color;
}
