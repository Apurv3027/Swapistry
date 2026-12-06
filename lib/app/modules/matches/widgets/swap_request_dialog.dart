import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../models/smart_match_model.dart';

class SwapRequestDraft {
  const SwapRequestDraft({
    required this.skillYouOffer,
    required this.skillYouWant,
    this.sessionDuration = '2 hours',
    this.exchangeType = SwapExchangeTypes.direct,
    this.sessionMode = SwapSessionModes.online,
    required this.message,
  });

  final String skillYouOffer;
  final String skillYouWant;
  final String sessionDuration;
  final String exchangeType;
  final String sessionMode;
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
  String _selectedDuration = '2 hours';
  String _selectedExchangeType = SwapExchangeTypes.direct;
  String _selectedSessionMode = SwapSessionModes.online;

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
      title: Text('Skill Exchange Request\nwith $partnerName'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softIvory,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.warmBeige),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'YOU OFFER',
                                style: TextStyle(
                                  color: AppColors.mutedGrey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedOffer.isNotEmpty
                                    ? _selectedOffer
                                    : 'Select skill',
                                style: const TextStyle(
                                  color: AppColors.darkPlum,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.swap_horiz_rounded,
                            color: AppColors.royalPlum,
                            size: 18,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'YOU WANT',
                                style: TextStyle(
                                  color: AppColors.mutedGrey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedWant.isNotEmpty
                                    ? _selectedWant
                                    : 'Select skill',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  color: AppColors.darkPlum,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: AppColors.warmBeige),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '$_selectedDuration · $_selectedExchangeType',
                            style: const TextStyle(
                              color: AppColors.mutedPlum,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.champagneGold.withValues(
                              alpha: 0.28,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Pending',
                            style: TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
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
                    labelText: 'YOU OFFER *',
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
                    labelText: 'YOU WANT *',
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
              DropdownButtonFormField<String>(
                initialValue: _selectedDuration,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Session duration *',
                  prefixIcon: Icon(Icons.schedule_rounded),
                ),
                items: SwapDurations.options
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedDuration = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedExchangeType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Exchange type *',
                  prefixIcon: Icon(Icons.handshake_outlined),
                ),
                items: SwapExchangeTypes.all
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedExchangeType = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedSessionMode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Session mode',
                  prefixIcon: Icon(Icons.devices_outlined),
                ),
                items: SwapSessionModes.all
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedSessionMode = value);
                  }
                },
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
                        sessionDuration: _selectedDuration,
                        exchangeType: _selectedExchangeType,
                        sessionMode: _selectedSessionMode,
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
