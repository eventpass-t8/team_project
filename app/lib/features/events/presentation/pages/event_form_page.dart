import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/entities/event_draft.dart';
import '../cubit/event_form_cubit.dart';
import '../validation/event_form_validators.dart';
import '../widgets/event_card.dart';
import '../../../../core/widgets/app_icon.dart';

/// New event (in a club) or edit an event. Pops `true` once saved, so the
/// previous screen reloads.
class EventFormPage extends StatelessWidget {
  const EventFormPage({super.key, this.eventId});

  /// `null` when creating.
  final String? eventId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EventFormCubit, EventFormState>(
      listenWhen: (_, current) => current is EventFormSaved,
      listener: (context, state) => context.pop(true),
      buildWhen: (_, current) => current is! EventFormSaved,
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(eventId == null ? 'New event' : 'Edit event'),
        ),
        body: switch (state) {
          EventFormLoadFailure(:final failure) => ErrorView(
            message: failure.message,
            onRetry: () => context.read<EventFormCubit>().startEdit(eventId!),
          ),
          EventFormReady() => _EventForm(state: state),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({required this.state});

  final EventFormReady state;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _description;
  late final TextEditingController _capacity;
  DateTime? _startsAt;
  DateTime? _endsAt;

  /// Client-side date errors (the date pickers are not text fields).
  Map<String, String> _dateErrors = const {};

  @override
  void initState() {
    super.initState();
    final CampusEvent? event = widget.state.initial;
    _title = TextEditingController(text: event?.title);
    _location = TextEditingController(text: event?.location);
    _description = TextEditingController(text: event?.description);
    _capacity = TextEditingController(text: event?.capacity?.toString());
    _startsAt = event?.startsAt;
    _endsAt = event?.endsAt;
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    _capacity.dispose();
    super.dispose();
  }

  void _submit() {
    final dateErrors = validateDates(
      startsAt: _startsAt,
      endsAt: _endsAt,
      isNew: !widget.state.isEditing,
      now: DateTime.now(),
    );
    final fieldsOk = _formKey.currentState!.validate();
    setState(() => _dateErrors = dateErrors);
    if (!fieldsOk || dateErrors.isNotEmpty) return;

    context.read<EventFormCubit>().submit(
      EventDraft(
        title: _title.text,
        description: _description.text,
        location: _location.text,
        startsAt: _startsAt!,
        endsAt: _endsAt!,
        capacity: parseCapacity(_capacity.text),
      ),
    );
  }

  Future<DateTime?> _pickDateTime(DateTime? current) async {
    final now = DateTime.now();
    final initial = current ?? now.add(const Duration(days: 1));
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (day == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final server = state.fieldErrors; // 422 from the API (F10)
    final otherFailure = state.failure != null && server.isEmpty
        ? state.failure!.message
        : null;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (otherFailure != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const AppIcon(AppIcons.error),
                title: Text(otherFailure),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _title,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Title',
              errorText: server['title'],
            ),
            validator: validateTitle,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _location,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Location',
              errorText: server['location'],
            ),
            validator: validateLocation,
          ),
          const SizedBox(height: 16),
          _DateField(
            label: 'Starts',
            value: _startsAt,
            error: _dateErrors['startsAt'] ?? server['startsAt'],
            onTap: () async {
              final picked = await _pickDateTime(_startsAt);
              if (picked == null) return;
              setState(() {
                _startsAt = picked;
                // Convenient default: a two-hour event.
                if (_endsAt == null || !_endsAt!.isAfter(picked)) {
                  _endsAt = picked.add(const Duration(hours: 2));
                }
              });
            },
          ),
          const SizedBox(height: 16),
          _DateField(
            label: 'Ends',
            value: _endsAt,
            error: _dateErrors['endsAt'] ?? server['endsAt'],
            onTap: () async {
              final picked = await _pickDateTime(_endsAt ?? _startsAt);
              if (picked != null) setState(() => _endsAt = picked);
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _capacity,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Places',
              helperText: 'Leave empty for unlimited places',
              errorText: server['capacity'],
            ),
            validator: validateCapacity,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            minLines: 4,
            maxLines: 10,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: 'Description',
              hintText: 'Programme, guest artists, dress code, what to bring…',
              alignLabelWithHint: true,
              errorText: server['description'],
            ),
            validator: validateDescription,
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: state.isSubmitting ? null : _submit,
            child: state.isSubmitting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(state.isEditing ? 'Save changes' : 'Publish event'),
          ),
        ],
      ),
    );
  }
}

/// A date + time chooser that looks like the text fields.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.error,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          suffixIcon: const AppIcon(AppIcons.calendarDots),
        ),
        child: Text(
          value == null
              ? 'Choose date and time'
              : formatEventDate(context, value!),
        ),
      ),
    );
  }
}
