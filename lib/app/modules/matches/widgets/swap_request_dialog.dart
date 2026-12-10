import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/swap_model.dart';
import '../../../data/models/user_model.dart';
import '../models/smart_match_model.dart';

enum _SwapRequestMode {
  twoWay,
  learnFromPartner,
  teachPartner,
}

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
  late final bool _canTwoWay;
  late final bool _canLearnFromPartner;
  late final bool _canTeachPartner;

  late _SwapRequestMode _mode;
  late String _selectedOffer;
  late String _selectedWant;
  String _selectedDuration = '2 hours';
  late String _selectedExchangeType;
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

    final me = widget.currentUser;
    final partner = widget.match.partner;

    _canTwoWay = me.isTeacher &&
        partner.isTeacher &&
        _myTeachOptions.isNotEmpty &&
        _partnerTeachOptions.isNotEmpty;
    _canLearnFromPartner =
        partner.isTeacher && _partnerTeachOptions.isNotEmpty;
    _canTeachPartner = me.isTeacher && _myTeachOptions.isNotEmpty;

    _mode = _pickDefaultMode(me, partner);
    _selectedExchangeType = _mode == _SwapRequestMode.twoWay
        ? SwapExchangeTypes.direct
        : SwapExchangeTypes.mentoring;
  }

  _SwapRequestMode _pickDefaultMode(UserModel me, UserModel partner) {
    // Pure Learner requesting a Teacher or Dual-role partner
    if (!me.isTeacher && _canLearnFromPartner) {
      return _SwapRequestMode.learnFromPartner;
    }
    // Pure Teacher offering to a pure Learner partner
    if (me.isTeacher && !partner.isTeacher && _canTeachPartner) {
      return _SwapRequestMode.teachPartner;
    }
    // Dual-role user learning from a Teacher-only partner when partner has no learning match
    if (me.isDualRole &&
        partner.isTeacher &&
        !partner.isLearner &&
        widget.match.youTeachTheyWant.isEmpty &&
        _canLearnFromPartner) {
      return _SwapRequestMode.learnFromPartner;
    }
    // Teacher-only offering mentorship to a Dual-role partner when Teacher doesn't learn back
    if (me.isTeacher &&
        !me.isLearner &&
        partner.isDualRole &&
        widget.match.theyTeachYouWant.isEmpty &&
        _canTeachPartner) {
      return _SwapRequestMode.teachPartner;
    }
    if (_canTwoWay) {
      return _SwapRequestMode.twoWay;
    }
    if (_canLearnFromPartner) {
      return _SwapRequestMode.learnFromPartner;
    }
    if (_canTeachPartner) {
      return _SwapRequestMode.teachPartner;
    }
    return _SwapRequestMode.twoWay;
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

  List<_SwapRequestMode> get _availableModes => [
        if (_canTwoWay) _SwapRequestMode.twoWay,
        if (_canLearnFromPartner) _SwapRequestMode.learnFromPartner,
        if (_canTeachPartner) _SwapRequestMode.teachPartner,
      ];

  bool get _hasAnyValidMode => _availableModes.isNotEmpty;

  String _modeLabel(_SwapRequestMode mode) {
    switch (mode) {
      case _SwapRequestMode.twoWay:
        return '2-Way Swap';
      case _SwapRequestMode.learnFromPartner:
        return 'Learn Only';
      case _SwapRequestMode.teachPartner:
        return 'Teach Only';
    }
  }

  @override
  Widget build(BuildContext context) {
    final partnerName = widget.match.partner.fullName.isNotEmpty
        ? widget.match.partner.fullName
        : 'this partner';

    final offerValue = _mode == _SwapRequestMode.learnFromPartner
        ? ''
        : _selectedOffer;
    final wantValue = _mode == _SwapRequestMode.teachPartner
        ? ''
        : _selectedWant;

    return AlertDialog(
      title: Text('Skill Exchange Request\nwith $partnerName'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_availableModes.length > 1) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _availableModes.map((m) {
                    final selected = _mode == m;
                    return ChoiceChip(
                      label: Text(_modeLabel(m)),
                      selected: selected,
                      selectedColor: AppColors.paleLavender,
                      labelStyle: TextStyle(
                        color:
                            selected ? AppColors.darkPlum : AppColors.mutedGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(
                        color: selected
                            ? AppColors.royalPlum
                            : AppColors.warmBeige,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _mode = m;
                          _selectedExchangeType = m == _SwapRequestMode.twoWay
                              ? SwapExchangeTypes.direct
                              : SwapExchangeTypes.mentoring;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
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
                              Text(
                                _mode == _SwapRequestMode.learnFromPartner
                                    ? 'YOUR ROLE'
                                    : 'YOU OFFER',
                                style: const TextStyle(
                                  color: AppColors.mutedGrey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                offerValue.isNotEmpty
                                    ? offerValue
                                    : 'Learner Only',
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
                              Text(
                                _mode == _SwapRequestMode.teachPartner
                                    ? 'PARTNER ROLE'
                                    : 'YOU WANT',
                                style: const TextStyle(
                                  color: AppColors.mutedGrey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                wantValue.isNotEmpty
                                    ? wantValue
                                    : 'Learner Only',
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
              if (_mode != _SwapRequestMode.learnFromPartner) ...[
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
                  ),
                const SizedBox(height: 12),
              ],
              if (_mode != _SwapRequestMode.teachPartner) ...[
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
                  ),
                const SizedBox(height: 12),
              ],
              if (!_hasAnyValidMode)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'At least one participant needs a teaching skill listed before requesting a session.',
                    style: TextStyle(color: AppColors.error, fontSize: 12.5),
                  ),
                ),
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
          onPressed: !_hasAnyValidMode
              ? null
              : () {
                  if (_formKey.currentState!.validate()) {
                    Navigator.of(context).pop(
                      SwapRequestDraft(
                        skillYouOffer: offerValue,
                        skillYouWant: wantValue,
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
