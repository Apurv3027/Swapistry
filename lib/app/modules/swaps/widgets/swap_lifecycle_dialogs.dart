import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';
import '../../../widgets/responsive_layout.dart';

class ScheduleSwapDraft {
  const ScheduleSwapDraft({
    required this.scheduledAt,
    required this.sessionMode,
    required this.meetingNote,
  });

  final DateTime scheduledAt;
  final String sessionMode;
  final String meetingNote;
}

Future<ScheduleSwapDraft?> showScheduleSwapDialog(
  BuildContext context, {
  required SwapModel swap,
}) {
  return showDialog<ScheduleSwapDraft>(
    context: context,
    builder: (_) => _ScheduleSwapDialog(swap: swap),
  );
}

class _ScheduleSwapDialog extends StatefulWidget {
  const _ScheduleSwapDialog({required this.swap});

  final SwapModel swap;

  @override
  State<_ScheduleSwapDialog> createState() => _ScheduleSwapDialogState();
}

class _ScheduleSwapDialogState extends State<_ScheduleSwapDialog> {
  late DateTime _selectedDateTime;
  late String _selectedMode;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _selectedDateTime = widget.swap.scheduledAt ??
        DateTime.now().add(const Duration(days: 1)).copyWith(
              hour: 18,
              minute: 0,
              second: 0,
              millisecond: 0,
            );
    _selectedMode =
        SwapSessionModes.all.contains(widget.swap.sessionMode)
            ? widget.swap.sessionMode
            : SwapSessionModes.online;
    _noteController = TextEditingController(text: widget.swap.meetingNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime.isBefore(now) ? now : _selectedDateTime,
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDateTime.hour,
        _selectedDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        _selectedDateTime.year,
        _selectedDateTime.month,
        _selectedDateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Schedule Swap Session'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Confirm date, time, and format so both partners are ready.',
              style: TextStyle(color: AppColors.mutedGrey, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_formatDate(_selectedDateTime)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(_formatTime(_selectedDateTime)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedMode,
              decoration: const InputDecoration(
                labelText: 'Session Mode',
                prefixIcon: Icon(Icons.devices_outlined),
              ),
              items: SwapSessionModes.all
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedMode = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Meeting Link or Location Note (Optional)',
                hintText: 'Google Meet link, cafe, or studio note...',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              ScheduleSwapDraft(
                scheduledAt: _selectedDateTime,
                sessionMode: _selectedMode,
                meetingNote: _noteController.text.trim(),
              ),
            );
          },
          child: const Text('Confirm Schedule'),
        ),
      ],
    );
  }
}

Future<String?> showDisputeSwapDialog(
  BuildContext context, {
  required String partnerName,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DisputeSwapDialog(partnerName: partnerName),
  );
}

class _DisputeSwapDialog extends StatefulWidget {
  const _DisputeSwapDialog({required this.partnerName});

  final String partnerName;

  @override
  State<_DisputeSwapDialog> createState() => _DisputeSwapDialogState();
}

class _DisputeSwapDialogState extends State<_DisputeSwapDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Raise Issue / Dispute'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Describe the issue with ${widget.partnerName.isNotEmpty ? widget.partnerName : 'this swap'}. Raising a dispute marks the swap as Disputed in both users\' history.',
                style: const TextStyle(
                  color: AppColors.mutedGrey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Issue Description *',
                  hintText: 'No-show, mismatched expectations, schedule issue...',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please explain the issue.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_reasonController.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.pureWhite,
          ),
          child: const Text('Mark Disputed'),
        ),
      ],
    );
  }
}

Future<bool> showConfirmSwapActionDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: const Text('Keep'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          style: destructive
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.pureWhite,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}

Future<void> showSwapDetailsSheet(
  BuildContext context, {
  required SwapModel swap,
  required String myUid,
  VoidCallback? onChat,
  VoidCallback? onRequestScheduleChat,
  VoidCallback? onAccept,
  VoidCallback? onReject,
  VoidCallback? onCancel,
  VoidCallback? onSchedule,
  VoidCallback? onStart,
  VoidCallback? onComplete,
  VoidCallback? onDispute,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: ResponsiveBreakpoints.sheetConstraints(680),
    backgroundColor: AppColors.scaffoldBackground,
    builder: (sheetCtx) {
      final partnerName = swap.partnerName(myUid);
      final sheetHeight = ResponsiveBreakpoints.adaptiveSheetHeight(
        sheetCtx,
        ratio: 0.85,
        maxHeight: 760,
      );

      String formatDateTime(DateTime? dt) {
        if (dt == null) return 'Not set';
        final d = dt.day.toString().padLeft(2, '0');
        final m = dt.month.toString().padLeft(2, '0');
        final hh = dt.hour.toString().padLeft(2, '0');
        final mm = dt.minute.toString().padLeft(2, '0');
        return '$d/$m/${dt.year} · $hh:$mm';
      }

      return SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: ResponsiveCenter(
                maxWidth: 640,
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Swap Details & History',
                            style: TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 18.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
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
                  maxWidth: 640,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: AppDecorations.card(radius: 20, withShadow: true),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    partnerName.isNotEmpty
                                        ? partnerName
                                        : 'Skill Partner',
                                    style: const TextStyle(
                                      color: AppColors.darkPlum,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.paleLavender,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    swap.statusLabel,
                                    style: const TextStyle(
                                      color: AppColors.royalPlum,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              swap.statusMeaning,
                              style: const TextStyle(
                                color: AppColors.mutedGrey,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _DetailMetaRow(
                              label: swap.canUserTeachInSwap(myUid)
                                  ? 'YOU OFFER'
                                  : 'YOUR ROLE',
                              value: swap.displayTeachLabel(myUid),
                            ),
                            const SizedBox(height: 8),
                            _DetailMetaRow(
                              label: swap.canUserLearnInSwap(myUid)
                                  ? 'YOU WANT'
                                  : 'PARTNER ROLE',
                              value: swap.displayLearnLabel(myUid),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1, color: AppColors.warmBeige),
                            ),
                            _DetailMetaRow(
                              label: 'Session Duration',
                              value: swap.sessionDuration,
                            ),
                            const SizedBox(height: 6),
                            _DetailMetaRow(
                              label: 'Exchange Type',
                              value: swap.exchangeType,
                            ),
                            const SizedBox(height: 6),
                            _DetailMetaRow(
                              label: 'Session Mode',
                              value: swap.sessionMode,
                            ),
                            if (swap.scheduledAt != null) ...[
                              const SizedBox(height: 6),
                              _DetailMetaRow(
                                label: 'Scheduled For',
                                value: formatDateTime(swap.scheduledAt),
                              ),
                            ],
                            if (swap.startedAt != null) ...[
                              const SizedBox(height: 6),
                              _DetailMetaRow(
                                label: 'Started At',
                                value: formatDateTime(swap.startedAt),
                              ),
                            ],
                            if (swap.completedAt != null) ...[
                              const SizedBox(height: 6),
                              _DetailMetaRow(
                                label: 'Completed At',
                                value: formatDateTime(swap.completedAt),
                              ),
                            ],
                            if (swap.meetingNote.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Meeting Note: ${swap.meetingNote}',
                                style: const TextStyle(
                                  color: AppColors.darkPlum,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            if (swap.isDisputed &&
                                swap.disputeReason.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.error.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  'Dispute Reason: ${swap.disputeReason}',
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (onChat != null)
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onChat();
                              },
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('Chat Partner'),
                            ),
                          if (onRequestScheduleChat != null)
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onRequestScheduleChat();
                              },
                              icon: const Icon(
                                Icons.schedule_send_outlined,
                                size: 17,
                              ),
                              label: Text(
                                swap.isScheduled
                                    ? 'Message Teacher to Reschedule'
                                    : 'Message Teacher to Schedule',
                              ),
                            ),
                          if (onAccept != null)
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onAccept();
                              },
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('Accept'),
                            ),
                          if (onReject != null)
                            OutlinedButton(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onReject();
                              },
                              child: const Text('Reject'),
                            ),
                          if (onSchedule != null)
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onSchedule();
                              },
                              style: AppButtonStyles.secondary,
                              icon: const Icon(
                                Icons.event_available_rounded,
                                size: 17,
                              ),
                              label: Text(
                                swap.isScheduled
                                    ? 'Reschedule'
                                    : 'Schedule Session',
                              ),
                            ),
                          if (onStart != null)
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onStart();
                              },
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('Start Session'),
                            ),
                          if (onComplete != null)
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onComplete();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.sageGreen,
                                foregroundColor: AppColors.pureWhite,
                              ),
                              icon: const Icon(Icons.task_alt_rounded, size: 17),
                              label: const Text('Mark Completed'),
                            ),
                          if (onCancel != null)
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onCancel();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 17),
                              label: const Text('Cancel Swap'),
                            ),
                          if (onDispute != null)
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                onDispute();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              icon: const Icon(Icons.flag_outlined, size: 17),
                              label: const Text('Raise Issue'),
                            ),
                        ],
                      ),
                      if (swap.statusHistory.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Swap Timeline',
                          style: TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: AppDecorations.card(radius: 18),
                          child: Column(
                            children: swap.statusHistory.reversed.map((entry) {
                              final ts = entry.timestamp;
                              final timeText = ts == null
                                  ? ''
                                  : '${ts.day}/${ts.month} ${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: AppColors.royalPlum,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  SwapStatus.labelFor(
                                                    entry.status,
                                                  ),
                                                  style: const TextStyle(
                                                    color: AppColors.darkPlum,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              if (timeText.isNotEmpty)
                                                Text(
                                                  timeText,
                                                  style: const TextStyle(
                                                    color: AppColors.mutedGrey,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (entry.note.isNotEmpty)
                                            Text(
                                              entry.note,
                                              style: const TextStyle(
                                                color: AppColors.mutedGrey,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _DetailMetaRow extends StatelessWidget {
  const _DetailMetaRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 124,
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
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
