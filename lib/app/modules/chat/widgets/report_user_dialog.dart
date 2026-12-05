import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ReportUserDraft {
  const ReportUserDraft({
    required this.reason,
    required this.details,
    required this.alsoBlock,
  });

  final String reason;
  final String details;
  final bool alsoBlock;
}

Future<ReportUserDraft?> showReportUserDialog(
  BuildContext context, {
  required String partnerName,
}) {
  return showDialog<ReportUserDraft>(
    context: context,
    builder: (_) => _ReportUserDialog(partnerName: partnerName),
  );
}

class _ReportUserDialog extends StatefulWidget {
  const _ReportUserDialog({required this.partnerName});

  final String partnerName;

  @override
  State<_ReportUserDialog> createState() => _ReportUserDialogState();
}

class _ReportUserDialogState extends State<_ReportUserDialog> {
  static const List<String> _reasons = [
    'Spam or scam',
    'Harassment or disrespectful behavior',
    'Inappropriate content',
    'Fake profile or misleading skills',
    'Safety concern',
  ];

  String _selectedReason = _reasons.first;
  final _detailsController = TextEditingController();
  bool _alsoBlock = true;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.pureWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        'Report ${widget.partnerName}',
        style: const TextStyle(
          color: AppColors.darkPlum,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select a reason. Reports help keep the Swapistry community safe.',
              style: TextStyle(
                color: AppColors.mutedGrey,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ..._reasons.map(
              (reason) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => setState(() => _selectedReason = reason),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedReason == reason
                          ? AppColors.paleLavender
                          : AppColors.softIvory,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedReason == reason
                            ? AppColors.royalPlum
                            : AppColors.warmBeige,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _selectedReason == reason
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: _selectedReason == reason
                              ? AppColors.royalPlum
                              : AppColors.mutedGrey,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            reason,
                            style: const TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Additional details (optional)',
                hintText: 'Share any helpful context...',
              ),
            ),
            CheckboxListTile(
              value: _alsoBlock,
              onChanged: (v) => setState(() => _alsoBlock = v ?? false),
              activeColor: AppColors.royalPlum,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'Also block ${widget.partnerName}',
                style: const TextStyle(
                  color: AppColors.darkPlum,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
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
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(
              ReportUserDraft(
                reason: _selectedReason,
                details: _detailsController.text.trim(),
                alsoBlock: _alsoBlock,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.pureWhite,
          ),
          child: const Text('Submit Report'),
        ),
      ],
    );
  }
}
