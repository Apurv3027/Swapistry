import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_model.dart';
import '../models/smart_match_model.dart';

class SwapRequestDraft {
  const SwapRequestDraft({
    required this.skillYouOffer,
    required this.skillYouWant,
    required this.message,
  });

  final String skillYouOffer;
  final String skillYouWant;
  final String message;
}

Future<SwapRequestDraft?> showSwapRequestDialog(
  BuildContext context, {
  required UserModel currentUser,
  required SmartMatchResult match,
}) {
  return showDialog<SwapRequestDraft>(
    context: context,
    builder: (_) => _SwapRequestDialog(
      currentUser: currentUser,
      match: match,
    ),
  );
}

class _SwapRequestDialog extends StatefulWidget {
  const _SwapRequestDialog({
    required this.currentUser,
    required this.match,
  });

  final UserModel currentUser;
  final SmartMatchResult match;

  @override
  State<_SwapRequestDialog> createState() => _SwapRequestDialogState();
}

class _SwapRequestDialogState extends State<_SwapRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  late final List<String> _myTeachOptions;
  late final List<String> _partnerTeachOptions;
  late String _selectedOffer;
  late String _selectedWant;

  @override
  void initState() {
    super.initState();
    _myTeachOptions = _uniqueNames([
      ...widget.match.youTeachTheyWant.map((s) => s.name),
      ...widget.currentUser.teachingSkillModels.map((s) => s.name),
    ]);
    _partnerTeachOptions = _uniqueNames([
      ...widget.match.theyTeachYouWant.map((s) => s.name),
      ...widget.match.partner.teachingSkillModels.map((s) => s.name),
    ]);

    _selectedOffer = widget.match.primaryPair?.youTeach.name ??
        (_myTeachOptions.isNotEmpty ? _myTeachOptions.first : '');
    _selectedWant = widget.match.primaryPair?.youLearn.name ??
        (_partnerTeachOptions.isNotEmpty ? _partnerTeachOptions.first : '');

    if (_selectedOffer.isNotEmpty && !_myTeachOptions.contains(_selectedOffer)) {
      _myTeachOptions.insert(0, _selectedOffer);
    }
    if (_selectedWant.isNotEmpty &&
        !_partnerTeachOptions.contains(_selectedWant)) {
      _partnerTeachOptions.insert(0, _selectedWant);
    }
  }

  List<String> _uniqueNames(List<String> raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in raw) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return result;
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final partnerName = widget.match.partner.fullName.isNotEmpty
        ? widget.match.partner.fullName
        : 'this partner';

    return AlertDialog(
      title: Text('Request Swap with $partnerName'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.softIvory,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.warmBeige),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.royalPlum,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Both users must accept before a swap becomes active.',
                        style: TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_myTeachOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _selectedOffer,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Skill You Will Teach *',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  items: _myTeachOptions
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedOffer = value);
                  },
                )
              else
                const Text(
                  'Add a teaching skill to your profile before sending a swap request.',
                  style: TextStyle(color: AppColors.error, fontSize: 12.5),
                ),
              const SizedBox(height: 12),
              if (_partnerTeachOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _selectedWant,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Skill You Want to Learn *',
                    prefixIcon: Icon(Icons.auto_awesome_outlined),
                  ),
                  items: _partnerTeachOptions
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedWant = value);
                  },
                )
              else
                const Text(
                  'This partner has no teaching skills listed yet.',
                  style: TextStyle(color: AppColors.error, fontSize: 12.5),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _messageController,
                maxLines: 2,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Intro Message (Optional)',
                  hintText: 'Share your goals or preferred schedule...',
                  prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (_myTeachOptions.isEmpty || _partnerTeachOptions.isEmpty)
              ? null
              : () {
                  if (_formKey.currentState!.validate()) {
                    Navigator.of(context).pop(
                      SwapRequestDraft(
                        skillYouOffer: _selectedOffer,
                        skillYouWant: _selectedWant,
                        message: _messageController.text.trim(),
                      ),
                    );
                  }
                },
          child: const Text('Send Request'),
        ),
      ],
    );
  }
}
