import 'package:flutter/material.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/skill_model.dart';
import '../../../widgets/responsive_layout.dart';
import 'suggest_skill_dialog.dart';

Future<SkillModel?> showSkillFormSheet(
  BuildContext context, {
  required bool isTeaching,
  SkillModel? existingSkill,
  bool? isEditing,
  List<SkillCategoryInfo> categories = SkillCatalog.categories,
  List<CatalogSkillItem> catalogItems = SkillCatalog.items,
  List<SkillSuggestionModel> communitySuggestions = const [],
  Future<SkillSuggestionModel?> Function({
    required String name,
    required String category,
    String description,
  })? onSuggestSkill,
}) {
  return showModalBottomSheet<SkillModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: ResponsiveBreakpoints.sheetConstraints(600),
    backgroundColor: AppColors.scaffoldBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _SkillFormSheet(
      isTeaching: isTeaching,
      existingSkill: existingSkill,
      isEditing: isEditing ?? existingSkill != null,
      categories: categories,
      catalogItems: catalogItems,
      communitySuggestions: communitySuggestions,
      onSuggestSkill: onSuggestSkill,
    ),
  );
}

class _SkillFormSheet extends StatefulWidget {
  const _SkillFormSheet({
    required this.isTeaching,
    this.existingSkill,
    required this.isEditing,
    required this.categories,
    required this.catalogItems,
    this.communitySuggestions = const [],
    this.onSuggestSkill,
  });

  final bool isTeaching;
  final SkillModel? existingSkill;
  final bool isEditing;
  final List<SkillCategoryInfo> categories;
  final List<CatalogSkillItem> catalogItems;
  final List<SkillSuggestionModel> communitySuggestions;
  final Future<SkillSuggestionModel?> Function({
    required String name,
    required String category,
    String description,
  })? onSuggestSkill;

  @override
  State<_SkillFormSheet> createState() => _SkillFormSheetState();
}

class _SkillFormSheetState extends State<_SkillFormSheet> {
  static const String _customOption = 'Custom...';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _customTeachingExpController;
  late final TextEditingController _customAvailabilityController;
  late final TextEditingController _customDurationController;
  late final TextEditingController _catalogSearchController;

  late final List<String> _categoryOptions;
  late String _category;
  late String _experience;
  late String _teachingMode;
  late String _teachingExpSelection;
  late String _availabilitySelection;
  late String _durationSelection;

  bool _isSuggested = false;
  String _catalogCategory = 'All';

  bool get _isEditing => widget.isEditing;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSkill;

    _categoryOptions = _buildCategoryOptions(existing?.category);
    _category = _resolveInitialCategory(existing?.category);

    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _catalogSearchController = TextEditingController();

    _experience = (existing != null &&
            SkillOptions.experiences.contains(existing.experience))
        ? existing.experience
        : 'Intermediate';
    _teachingMode = (existing != null &&
            SkillOptions.teachingModes.contains(existing.teachingMode))
        ? existing.teachingMode
        : 'Both';
    _isSuggested = existing?.isSuggested ?? false;

    final rawTeachingExp = existing?.teachingExperience.trim() ?? '1 year';
    if (SkillOptions.teachingExperiences.contains(rawTeachingExp)) {
      _teachingExpSelection = rawTeachingExp;
      _customTeachingExpController = TextEditingController();
    } else if (rawTeachingExp.isEmpty || rawTeachingExp == 'N/A') {
      _teachingExpSelection = '1 year';
      _customTeachingExpController = TextEditingController();
    } else {
      _teachingExpSelection = _customOption;
      _customTeachingExpController = TextEditingController(
        text: rawTeachingExp,
      );
    }

    final rawAvailability = existing?.availability.trim() ?? 'Weekends';
    if (SkillOptions.availabilities.contains(rawAvailability)) {
      _availabilitySelection = rawAvailability;
      _customAvailabilityController = TextEditingController();
    } else {
      _availabilitySelection = _customOption;
      _customAvailabilityController = TextEditingController(
        text: rawAvailability,
      );
    }

    final rawDuration = existing?.sessionDuration.trim() ?? '1 hour';
    if (SkillOptions.sessionDurations.contains(rawDuration)) {
      _durationSelection = rawDuration;
      _customDurationController = TextEditingController();
    } else {
      _durationSelection = _customOption;
      _customDurationController = TextEditingController(text: rawDuration);
    }
  }

  List<String> _buildCategoryOptions(String? existingCategory) {
    final seen = <String>{};
    final result = <String>[];
    for (final cat in widget.categories) {
      if (seen.add(cat.name.toLowerCase())) {
        result.add(cat.name);
      }
    }
    for (final fallback in SkillCatalog.allCategoryNames) {
      if (seen.add(fallback.toLowerCase())) {
        result.add(fallback);
      }
    }
    final existing = existingCategory?.trim() ?? '';
    if (existing.isNotEmpty && seen.add(existing.toLowerCase())) {
      result.add(existing);
    }
    return result;
  }

  String _resolveInitialCategory(String? existingCategory) {
    final target = existingCategory?.trim() ?? '';
    if (target.isNotEmpty) {
      for (final option in _categoryOptions) {
        if (option.toLowerCase() == target.toLowerCase()) {
          return option;
        }
      }
    }
    return _categoryOptions.contains('Programming')
        ? 'Programming'
        : _categoryOptions.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _customTeachingExpController.dispose();
    _customAvailabilityController.dispose();
    _customDurationController.dispose();
    _catalogSearchController.dispose();
    super.dispose();
  }

  void _applyCatalogSkill({
    required String name,
    required String category,
    required String description,
    bool suggested = false,
  }) {
    setState(() {
      _nameController.text = name;
      _category = _resolveInitialCategory(category);
      if (_descriptionController.text.trim().isEmpty &&
          description.isNotEmpty) {
        _descriptionController.text = description;
      }
      _isSuggested = suggested;
    });
  }

  Future<void> _handleSuggestSkill() async {
    final draft = await showSuggestSkillDialog(
      context,
      initialName: _catalogSearchController.text.trim(),
      initialCategory: _category,
      categoryOptions: _categoryOptions,
    );
    if (draft == null || !mounted) return;

    if (widget.onSuggestSkill != null) {
      final created = await widget.onSuggestSkill!(
        name: draft.name,
        category: draft.category,
        description: draft.description,
      );
      if (!mounted || created == null) return;
      _applyCatalogSkill(
        name: created.name,
        category: created.category,
        description: created.description,
        suggested: true,
      );
      return;
    }

    _applyCatalogSkill(
      name: draft.name,
      category: draft.category,
      description: draft.description,
      suggested: true,
    );
  }

  List<CatalogSkillItem> _filteredCatalog() {
    final query = _catalogSearchController.text.trim().toLowerCase();
    final category = _catalogCategory.trim().toLowerCase();

    return widget.catalogItems.where((item) {
      if (category != 'all' && item.category.toLowerCase() != category) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.defaultDescription.toLowerCase().contains(query);
    }).toList();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.existingSkill;
    final name = _nameController.text.trim();

    final teachingExperience = !widget.isTeaching
        ? 'N/A'
        : (_teachingExpSelection == _customOption
            ? _customTeachingExpController.text.trim()
            : _teachingExpSelection);
    final availability = _availabilitySelection == _customOption
        ? _customAvailabilityController.text.trim()
        : _availabilitySelection;
    final sessionDuration = _durationSelection == _customOption
        ? _customDurationController.text.trim()
        : _durationSelection;

    final model = SkillModel(
      id: existing?.id ?? SkillModel.generateId(name),
      name: name,
      category: _category,
      experience: _experience,
      teachingExperience: teachingExperience,
      description: _descriptionController.text.trim(),
      teachingMode: _teachingMode,
      availability: availability,
      sessionDuration: sessionDuration,
      isSuggested: _isSuggested,
    );

    Navigator.of(context).pop(model);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = ResponsiveBreakpoints.adaptiveSheetHeight(
      context,
      ratio: _isEditing ? 0.82 : 0.9,
      maxHeight: 780,
    );

    final catalogMatches = _filteredCatalog();
    final customMatches = widget.communitySuggestions.where((item) {
      if (_catalogCategory != 'All' &&
          item.category.toLowerCase() != _catalogCategory.toLowerCase()) {
        return false;
      }
      final q = _catalogSearchController.text.trim().toLowerCase();
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            // Pinned Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: ResponsiveCenter(
                maxWidth: 560,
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
                        Expanded(
                          child: Text(
                            _isEditing
                                ? 'Edit Skill'
                                : widget.isTeaching
                                    ? 'Add Teaching Skill'
                                    : 'Add Learning Skill',
                            style: const TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 20,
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
            // Scrollable Form Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: ResponsiveCenter(
                  maxWidth: 560,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_isEditing) ...[
                          _buildCatalogPicker(catalogMatches, customMatches),
                          const SizedBox(height: 14),
                        ],
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppDecorations.card(
                            radius: 20,
                            withShadow: true,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Skill Name *',
                                  hintText: 'e.g. Flutter Development',
                                  prefixIcon: Icon(Icons.star_outline_rounded),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Skill name is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _category,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Category *',
                                  prefixIcon: Icon(Icons.category_outlined),
                                ),
                                items: _categoryOptions
                                    .map(
                                      (category) => DropdownMenuItem(
                                        value: category,
                                        child: Text(category),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _category = value);
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              _SectionLabel(
                                text: widget.isTeaching
                                    ? 'Experience Level *'
                                    : 'Current Experience *',
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: SkillOptions.experiences.map((level) {
                                  final selected = _experience == level;
                                  return ChoiceChip(
                                    label: Text(level),
                                    selected: selected,
                                    showCheckmark: false,
                                    onSelected: (_) {
                                      setState(() => _experience = level);
                                    },
                                  );
                                }).toList(),
                              ),
                              if (widget.isTeaching) ...[
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  initialValue: _teachingExpSelection,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Teaching Experience *',
                                    prefixIcon: Icon(Icons.history_edu_outlined),
                                  ),
                                  items: [
                                    ...SkillOptions.teachingExperiences,
                                    _customOption,
                                  ]
                                      .map(
                                        (exp) => DropdownMenuItem(
                                          value: exp,
                                          child: Text(exp),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(
                                        () => _teachingExpSelection = value,
                                      );
                                    }
                                  },
                                ),
                                if (_teachingExpSelection == _customOption) ...[
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _customTeachingExpController,
                                    decoration: const InputDecoration(
                                      labelText: 'Specify Teaching Experience *',
                                      hintText: 'e.g. 18 months',
                                      prefixIcon: Icon(Icons.edit_outlined),
                                    ),
                                    validator: (value) {
                                      if (widget.isTeaching &&
                                          _teachingExpSelection ==
                                              _customOption &&
                                          (value == null ||
                                              value.trim().isEmpty)) {
                                        return 'Please specify teaching experience';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ],
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Description *',
                                  hintText: 'e.g. Flutter app development',
                                  prefixIcon: Icon(Icons.description_outlined),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Description is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              const _SectionLabel(text: 'Teaching Mode *'),
                              const SizedBox(height: 8),
                              _TeachingModeSelector(
                                selectedMode: _teachingMode,
                                onChanged: (mode) {
                                  setState(() => _teachingMode = mode);
                                },
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _availabilitySelection,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Availability *',
                                  prefixIcon:
                                      Icon(Icons.calendar_today_outlined),
                                ),
                                items: [
                                  ...SkillOptions.availabilities,
                                  _customOption,
                                ]
                                    .map(
                                      (slot) => DropdownMenuItem(
                                        value: slot,
                                        child: Text(slot),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(
                                      () => _availabilitySelection = value,
                                    );
                                  }
                                },
                              ),
                              if (_availabilitySelection == _customOption) ...[
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _customAvailabilityController,
                                  decoration: const InputDecoration(
                                    labelText: 'Specify Availability *',
                                    hintText: 'e.g. Sat & Sun mornings',
                                    prefixIcon: Icon(Icons.edit_outlined),
                                  ),
                                  validator: (value) {
                                    if (_availabilitySelection ==
                                            _customOption &&
                                        (value == null ||
                                            value.trim().isEmpty)) {
                                      return 'Please specify availability';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _durationSelection,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Session Duration *',
                                  prefixIcon: Icon(Icons.schedule_rounded),
                                ),
                                items: [
                                  ...SkillOptions.sessionDurations,
                                  _customOption,
                                ]
                                    .map(
                                      (dur) => DropdownMenuItem(
                                        value: dur,
                                        child: Text(dur),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _durationSelection = value);
                                  }
                                },
                              ),
                              if (_durationSelection == _customOption) ...[
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _customDurationController,
                                  decoration: const InputDecoration(
                                    labelText: 'Specify Session Duration *',
                                    hintText: 'e.g. 90 mins',
                                    prefixIcon: Icon(Icons.edit_outlined),
                                  ),
                                  validator: (value) {
                                    if (_durationSelection == _customOption &&
                                        (value == null ||
                                            value.trim().isEmpty)) {
                                      return 'Please specify session duration';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Pinned Footer CTA
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.pureWhite,
                border: Border(top: BorderSide(color: AppColors.warmBeige)),
              ),
              child: ResponsiveCenter(
                maxWidth: 560,
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: Text(
                      _isEditing ? 'Save Changes' : 'Add Skill',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildCatalogPicker(
    List<CatalogSkillItem> catalogMatches,
    List<SkillSuggestionModel> customMatches,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Browse Catalog or Suggest New Skill',
            style: TextStyle(
              color: AppColors.darkPlum,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _catalogSearchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search catalog',
              hintText: 'e.g. Flutter, Guitar, Photography, Yoga',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'All',
                ...widget.categories.map((c) => c.name),
              ].map((cat) {
                final selected = _catalogCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() => _catalogCategory = cat);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          if (catalogMatches.isEmpty && customMatches.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'No catalog match found. Suggest a new skill below!',
                style: TextStyle(
                  color: AppColors.mutedGrey,
                  fontSize: 12.5,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...catalogMatches.take(8).map((item) {
                  final isPicked = _nameController.text.trim().toLowerCase() ==
                      item.name.toLowerCase();
                  return ActionChip(
                    backgroundColor: isPicked
                        ? AppColors.paleLavender
                        : AppColors.softIvory,
                    side: BorderSide(
                      color:
                          isPicked ? AppColors.royalPlum : AppColors.warmBeige,
                    ),
                    avatar: Icon(
                      item.icon,
                      size: 16,
                      color: AppColors.royalPlum,
                    ),
                    label: Text(
                      item.name,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _applyCatalogSkill(
                      name: item.name,
                      category: item.category,
                      description: item.defaultDescription,
                    ),
                  );
                }),
                ...customMatches.take(4).map((item) {
                  return ActionChip(
                    backgroundColor:
                        AppColors.champagneGold.withValues(alpha: 0.22),
                    side: const BorderSide(color: AppColors.champagneGold),
                    avatar: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: AppColors.darkPlum,
                    ),
                    label: Text(
                      item.name,
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _applyCatalogSkill(
                      name: item.name,
                      category: item.category,
                      description: item.description,
                      suggested: true,
                    ),
                  );
                }),
              ],
            ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _handleSuggestSkill,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.mutedPlum,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
              label: const Text(
                'Can\'t find your skill? Suggest a new skill',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeachingModeSelector extends StatelessWidget {
  const _TeachingModeSelector({
    required this.selectedMode,
    required this.onChanged,
  });

  final String selectedMode;
  final ValueChanged<String> onChanged;

  IconData _iconFor(String mode) {
    switch (mode) {
      case 'Online':
        return Icons.videocam_outlined;
      case 'Offline':
        return Icons.location_on_outlined;
      default:
        return Icons.swap_horiz_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.softIvory,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warmBeige),
      ),
      child: Row(
        children: SkillOptions.teachingModes.map((mode) {
          final selected = selectedMode == mode;
          return Expanded(
            child: Material(
              color: selected ? AppColors.royalPlum : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: () => onChanged(mode),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _iconFor(mode),
                        size: 15,
                        color: selected
                            ? AppColors.pureWhite
                            : AppColors.mutedPlum,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          mode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? AppColors.pureWhite
                                : AppColors.darkPlum,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.darkPlum,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
