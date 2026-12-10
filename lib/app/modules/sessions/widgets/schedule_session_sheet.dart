import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/session_model.dart';
import '../../../data/models/swap_model.dart';
import '../../../widgets/responsive_layout.dart';
import 'session_calendar_widget.dart';

class ScheduleSessionResult {
  const ScheduleSessionResult({
    required this.swap,
    required this.teacherUid,
    required this.learnerUid,
    required this.skillName,
    required this.durationMinutes,
    required this.startTime,
    required this.mode,
    required this.meetingLink,
    required this.locationNote,
    required this.reminderMinutesBefore,
  });

  final SwapModel swap;
  final String teacherUid;
  final String learnerUid;
  final String skillName;
  final int durationMinutes;
  final DateTime startTime;
  final String mode;
  final String meetingLink;
  final String locationNote;
  final int reminderMinutesBefore;
}

Future<ScheduleSessionResult?> showScheduleSessionSheet(
  BuildContext context, {
  required String myUid,
  required List<SwapModel> availableSwaps,
  required List<SessionModel> existingSessions,
  SwapModel? initialSwap,
  SessionModel? editingSession,
  String Function({
    required SwapModel swap,
    required String teacherUid,
    required String skillName,
  })? availabilityLookup,
  VoidCallback? onOpenGoogleMeetCreator,
}) {
  return showModalBottomSheet<ScheduleSessionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: ResponsiveBreakpoints.sheetConstraints(700),
    backgroundColor: AppColors.scaffoldBackground,
    builder: (_) => _ScheduleSessionSheet(
      myUid: myUid,
      availableSwaps: availableSwaps,
      existingSessions: existingSessions,
      initialSwap: initialSwap,
      editingSession: editingSession,
      availabilityLookup: availabilityLookup,
      onOpenGoogleMeetCreator: onOpenGoogleMeetCreator,
    ),
  );
}

class _ScheduleSessionSheet extends StatefulWidget {
  const _ScheduleSessionSheet({
    required this.myUid,
    required this.availableSwaps,
    required this.existingSessions,
    this.initialSwap,
    this.editingSession,
    this.availabilityLookup,
    this.onOpenGoogleMeetCreator,
  });

  final String myUid;
  final List<SwapModel> availableSwaps;
  final List<SessionModel> existingSessions;
  final SwapModel? initialSwap;
  final SessionModel? editingSession;
  final String Function({
    required SwapModel swap,
    required String teacherUid,
    required String skillName,
  })? availabilityLookup;
  final VoidCallback? onOpenGoogleMeetCreator;

  @override
  State<_ScheduleSessionSheet> createState() => _ScheduleSessionSheetState();
}

class _ScheduleSessionSheetState extends State<_ScheduleSessionSheet> {
  final _formKey = GlobalKey<FormState>();
  late SwapModel _selectedSwap;
  late bool _iAmTeaching;
  late int _durationMinutes;
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _selectedMode;
  late int _reminderMinutes;
  late final TextEditingController _meetController;
  late final TextEditingController _locationController;

  bool get _isRescheduling => widget.editingSession != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingSession;
    _selectedSwap = widget.initialSwap ??
        widget.availableSwaps.first;

    if (editing != null) {
      _iAmTeaching = editing.teacherUid == widget.myUid;
      _durationMinutes = editing.durationMinutes;
      _selectedDate = DateTime(
        editing.startTime.year,
        editing.startTime.month,
        editing.startTime.day,
      );
      _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
      _selectedTime = TimeOfDay(
        hour: editing.startTime.hour,
        minute: editing.startTime.minute,
      );
      _selectedMode = editing.mode;
      _reminderMinutes = editing.reminderMinutesBefore;
      _meetController = TextEditingController(text: editing.meetingLink);
      _locationController = TextEditingController(text: editing.locationNote);
    } else {
      _iAmTeaching = true;
      _durationMinutes =
          SessionDurations.minutesFromLabel(_selectedSwap.sessionDuration);
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
      _selectedTime = const TimeOfDay(hour: 17, minute: 0);
      _selectedMode = _selectedSwap.sessionMode == SessionMeetingMode.offline
          ? SessionMeetingMode.offline
          : SessionMeetingMode.online;
      _reminderMinutes = 30;
      _meetController = TextEditingController();
      _locationController = TextEditingController(text: _selectedSwap.meetingNote);
    }
  }

  @override
  void dispose() {
    _meetController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String get _teacherUid =>
      _iAmTeaching ? widget.myUid : _selectedSwap.partnerUid(widget.myUid);

  String get _learnerUid =>
      _iAmTeaching ? _selectedSwap.partnerUid(widget.myUid) : widget.myUid;

  String get _teacherName {
    final name = _teacherUid == _selectedSwap.requesterUid
        ? _selectedSwap.requesterName
        : _selectedSwap.recipientName;
    return name.isNotEmpty ? name : 'Teacher';
  }

  String get _learnerName {
    final name = _learnerUid == _selectedSwap.requesterUid
        ? _selectedSwap.requesterName
        : _selectedSwap.recipientName;
    return name.isNotEmpty ? name : 'Learner';
  }

  String get _skillName => _iAmTeaching
      ? _selectedSwap.skillYouTeach(widget.myUid)
      : _selectedSwap.skillYouLearn(widget.myUid);

  String get _availabilityLabel =>
      widget.availabilityLookup?.call(
        swap: _selectedSwap,
        teacherUid: _teacherUid,
        skillName: _skillName,
      ) ??
      'Flexible';

  DateTime get _startDateTime => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

  DateTime get _endDateTime =>
      _startDateTime.add(Duration(minutes: _durationMinutes));

  Future<void> _pickCustomTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked == null) return;
    setState(() => _selectedTime = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (!_startDateTime.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a future date and time.')),
      );
      return;
    }

    Navigator.of(context).pop(
      ScheduleSessionResult(
        swap: _selectedSwap,
        teacherUid: _teacherUid,
        learnerUid: _learnerUid,
        skillName: _skillName,
        durationMinutes: _durationMinutes,
        startTime: _startDateTime,
        mode: _selectedMode,
        meetingLink: _selectedMode == SessionMeetingMode.online
            ? GoogleMeetHelper.normalizeMeetingUrl(_meetController.text)
            : '',
        locationNote: _locationController.text.trim(),
        reminderMinutesBefore: _reminderMinutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slots = SessionAvailabilityHelper.candidateSlots(
      availability: _availabilityLabel,
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = ResponsiveBreakpoints.adaptiveSheetHeight(
      context,
      ratio: 0.92,
      maxHeight: 860,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: ResponsiveCenter(
              maxWidth: 680,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.warmBeige,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isRescheduling
                              ? 'Reschedule Session'
                              : 'Schedule Swap Session',
                          style: const TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.mutedGrey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.warmBeige),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: ResponsiveCenter(
                maxWidth: 680,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isRescheduling && widget.availableSwaps.length > 1) ...[
                        DropdownButtonFormField<String>(
                          initialValue: _selectedSwap.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Accepted Swap Partner *',
                            prefixIcon: Icon(Icons.swap_horiz_rounded),
                          ),
                          items: widget.availableSwaps
                              .map(
                                (swap) => DropdownMenuItem(
                                  value: swap.id,
                                  child: Text(
                                    '${swap.partnerName(widget.myUid)} (${swap.skillYouTeach(widget.myUid)} <-> ${swap.skillYouLearn(widget.myUid)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (id) {
                            if (id == null) return;
                            final found = widget.availableSwaps.firstWhere(
                              (s) => s.id == id,
                            );
                            setState(() {
                              _selectedSwap = found;
                              _iAmTeaching = true;
                              _durationMinutes =
                                  SessionDurations.minutesFromLabel(
                                found.sessionDuration,
                              );
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (!_isRescheduling) ...[
                        const Text(
                          'Session Role Assignment',
                          style: TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.paleLavender.withValues(
                              alpha: 0.45,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.royalPlum.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.school_outlined,
                                size: 18,
                                color: AppColors.royalPlum,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Teacher: $_teacherName · Learner: $_learnerName · Skill: $_skillName',
                                  style: const TextStyle(
                                    color: AppColors.darkPlum,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Select Date',
                            style: TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.paleLavender,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Teacher availability: $_availabilityLabel',
                              style: const TextStyle(
                                color: AppColors.royalPlum,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SessionCalendarWidget(
                        displayedMonth: _displayedMonth,
                        selectedDate: _selectedDate,
                        sessions: widget.existingSessions,
                        availabilityFilter: _availabilityLabel,
                        disablePastDates: true,
                        onPreviousMonth: () => setState(() {
                          _displayedMonth = DateTime(
                            _displayedMonth.year,
                            _displayedMonth.month - 1,
                          );
                        }),
                        onNextMonth: () => setState(() {
                          _displayedMonth = DateTime(
                            _displayedMonth.year,
                            _displayedMonth.month + 1,
                          );
                        }),
                        onSelectDate: (date) =>
                            setState(() => _selectedDate = date),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Session Duration',
                        style: TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SessionDurations.optionsMinutes.map((mins) {
                          final selected = _durationMinutes == mins;
                          return ChoiceChip(
                            label: Text(SessionDurations.labelForMinutes(mins)),
                            selected: selected,
                            selectedColor: AppColors.paleLavender,
                            labelStyle: TextStyle(
                              color: selected
                                  ? AppColors.darkPlum
                                  : AppColors.mutedGrey,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.royalPlum
                                  : AppColors.warmBeige,
                            ),
                            onSelected: (_) =>
                                setState(() => _durationMinutes = mins),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Time Slot',
                              style: TextStyle(
                                color: AppColors.darkPlum,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _pickCustomTime,
                            icon: const Icon(Icons.access_time_rounded, size: 16),
                            label: const Text('Custom Time'),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: slots.map((slot) {
                          final slotStart = DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                            _selectedDate.day,
                            slot.hour,
                            slot.minute,
                          );
                          final slotEnd = slotStart.add(
                            Duration(minutes: _durationMinutes),
                          );
                          final booked = SessionAvailabilityHelper.hasConflict(
                            startTime: slotStart,
                            endTime: slotEnd,
                            existingSessions: widget.existingSessions,
                            ignoreSessionId: widget.editingSession?.id,
                          );
                          final isSelected = _selectedTime.hour == slot.hour &&
                              _selectedTime.minute == slot.minute;

                          return ChoiceChip(
                            label: Text(
                              booked
                                  ? '${SessionModel.formatTime(slotStart)} (Booked)'
                                  : SessionModel.formatTime(slotStart),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.paleLavender,
                            labelStyle: TextStyle(
                              color: booked
                                  ? AppColors.mutedGrey
                                  : isSelected
                                      ? AppColors.darkPlum
                                      : AppColors.mutedGrey,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.royalPlum
                                  : AppColors.warmBeige,
                            ),
                            onSelected: booked
                                ? null
                                : (_) => setState(() => _selectedTime = slot),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Meeting Mode',
                        style: TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _ModeChoiceTile(
                              label: 'Online (Google Meet)',
                              icon: Icons.videocam_outlined,
                              selected:
                                  _selectedMode == SessionMeetingMode.online,
                              onTap: () => setState(
                                () => _selectedMode = SessionMeetingMode.online,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ModeChoiceTile(
                              label: 'Offline (In Person)',
                              icon: Icons.location_on_outlined,
                              selected:
                                  _selectedMode == SessionMeetingMode.offline,
                              onTap: () => setState(
                                () => _selectedMode = SessionMeetingMode.offline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedMode == SessionMeetingMode.online) ...[
                        TextFormField(
                          controller: _meetController,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: 'Google Meet Link',
                            hintText: 'https://meet.google.com/abc-defg-hij',
                            prefixIcon: const Icon(Icons.video_call_outlined),
                            suffixIcon: widget.onOpenGoogleMeetCreator != null
                                ? IconButton(
                                    tooltip: 'Create Google Meet Link',
                                    onPressed: widget.onOpenGoogleMeetCreator,
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      color: AppColors.royalPlum,
                                    ),
                                  )
                                : null,
                          ),
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final normalized =
                                GoogleMeetHelper.normalizeMeetingUrl(trimmed);
                            if (!GoogleMeetHelper.isValidMeetingUrl(
                              normalized,
                            )) {
                              return 'Enter a valid https:// meeting URL';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        if (widget.onOpenGoogleMeetCreator != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: widget.onOpenGoogleMeetCreator,
                              icon: const Icon(
                                Icons.add_link_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                'Open meet.google.com/new & paste link',
                              ),
                            ),
                          ),
                      ],
                      TextFormField(
                        controller: _locationController,
                        maxLines: 2,
                        maxLength: 300,
                        decoration: InputDecoration(
                          labelText: _selectedMode == SessionMeetingMode.online
                              ? 'Agenda or Preparation Note (Optional)'
                              : 'Meeting Venue / Address *',
                          hintText: _selectedMode == SessionMeetingMode.online
                              ? 'Topics to cover or repo link...'
                              : 'Cafe, library, coworking space address...',
                          prefixIcon: const Icon(Icons.note_alt_outlined),
                        ),
                        validator: (value) {
                          if (_selectedMode == SessionMeetingMode.offline &&
                              (value == null || value.trim().isEmpty)) {
                            return 'Please enter the offline meeting venue.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        initialValue: _reminderMinutes,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Session Reminder',
                          prefixIcon: Icon(Icons.notifications_active_outlined),
                        ),
                        items: SessionReminderOptions.values
                            .map(
                              (mins) => DropdownMenuItem(
                                value: mins,
                                child: Text(
                                  SessionReminderOptions.labelForMinutes(mins),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _reminderMinutes = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: AppDecorations.card(radius: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Session Summary',
                              style: TextStyle(
                                color: AppColors.darkPlum,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _SummaryRow(label: 'Teacher', value: _teacherName),
                            _SummaryRow(label: 'Learner', value: _learnerName),
                            _SummaryRow(label: 'Skill', value: _skillName),
                            _SummaryRow(
                              label: 'Date',
                              value: SessionModel.formatFullDate(_startDateTime),
                            ),
                            _SummaryRow(
                              label: 'Time',
                              value:
                                  '${SessionModel.formatTime(_startDateTime)} – ${SessionModel.formatTime(_endDateTime)}',
                            ),
                            _SummaryRow(label: 'Mode', value: _selectedMode),
                            const _SummaryRow(label: 'Status', value: 'Scheduled'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _submit,
                          icon: const Icon(Icons.event_available_rounded),
                          label: Text(
                            _isRescheduling
                                ? 'Save Rescheduled Session'
                                : 'Confirm Session Schedule',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ModeChoiceTile extends StatelessWidget {
  const _ModeChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.paleLavender : AppColors.pureWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.royalPlum : AppColors.warmBeige,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.royalPlum : AppColors.mutedGrey,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppColors.darkPlum : AppColors.mutedGrey,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedGrey,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.darkPlum,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
