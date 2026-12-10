import 'package:flutter/material.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/responsive_layout.dart';
import '../models/explore_models.dart';

class ExploreFilterResult {
  const ExploreFilterResult({
    required this.filters,
    required this.sortOption,
  });

  final ExploreFilterState filters;
  final ExploreSortOption sortOption;
}

Future<ExploreFilterResult?> showExploreFilterSheet(
  BuildContext context, {
  required ExploreFilterState initialFilters,
  required ExploreSortOption initialSort,
  required List<SkillCategoryInfo> categories,
}) {
  return showModalBottomSheet<ExploreFilterResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: ResponsiveBreakpoints.sheetConstraints(620),
    backgroundColor: AppColors.scaffoldBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _ExploreFilterSheet(
      initialFilters: initialFilters,
      initialSort: initialSort,
      categories: categories,
    ),
  );
}

class _ExploreFilterSheet extends StatefulWidget {
  const _ExploreFilterSheet({
    required this.initialFilters,
    required this.initialSort,
    required this.categories,
  });

  final ExploreFilterState initialFilters;
  final ExploreSortOption initialSort;
  final List<SkillCategoryInfo> categories;

  @override
  State<_ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<_ExploreFilterSheet> {
  late ExploreFilterState _filters;
  late ExploreSortOption _sort;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _sort = widget.initialSort;
  }

  void _resetAll() {
    setState(() {
      _filters = const ExploreFilterState();
      _sort = ExploreSortOption.bestMatch;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = ResponsiveBreakpoints.adaptiveSheetHeight(
      context,
      ratio: 0.86,
      maxHeight: 760,
    );

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: ResponsiveCenter(
              maxWidth: 580,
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
                          'Filter & Sort',
                          style: TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _resetAll,
                        child: const Text('Reset'),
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: ResponsiveCenter(
                maxWidth: 580,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FilterCard(
                      title: 'Sort By',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ExploreSortOption.values.map((option) {
                          return ChoiceChip(
                            label: Text(option.label),
                            selected: _sort == option,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _sort = option),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Distance',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Any'),
                            selected: _filters.distanceKm == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearDistance: true,
                              ),
                            ),
                          ),
                          ...ExploreFilterState.distanceOptions.map((km) {
                            return ChoiceChip(
                              label: Text('${km.toInt()} km'),
                              selected: _filters.distanceKm == km,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  distanceKm: km,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Rating',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Any'),
                            selected: _filters.minRating == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearMinRating: true,
                              ),
                            ),
                          ),
                          ...ExploreFilterState.ratingOptions.map((rating) {
                            final label = rating == rating.roundToDouble()
                                ? '${rating.toInt()}+'
                                : '$rating+';
                            return ChoiceChip(
                              label: Text(label),
                              selected: _filters.minRating == rating,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  minRating: rating,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Experience',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _filters.experience == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearExperience: true,
                              ),
                            ),
                          ),
                          ...ExploreFilterState.experienceOptions.map((level) {
                            return ChoiceChip(
                              label: Text(level),
                              selected: _filters.experience == level,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  experience: level,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Session Type',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _filters.sessionType == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearSessionType: true,
                              ),
                            ),
                          ),
                          ...ExploreFilterState.sessionTypeOptions.map((mode) {
                            return ChoiceChip(
                              label: Text(mode),
                              selected: _filters.sessionType == mode,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  sessionType: mode,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Availability',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Any'),
                            selected: _filters.availability == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearAvailability: true,
                              ),
                            ),
                          ),
                          ...ExploreFilterState.availabilityOptions.map((slot) {
                            return ChoiceChip(
                              label: Text(slot),
                              selected: _filters.availability == slot,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  availability: slot,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _FilterCard(
                      title: 'Category',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _filters.category == null,
                            showCheckmark: false,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(
                                clearCategory: true,
                              ),
                            ),
                          ),
                          ...widget.categories.map((cat) {
                            return ChoiceChip(
                              label: Text(cat.name),
                              selected: _filters.category == cat.name,
                              showCheckmark: false,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  category: cat.name,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              color: AppColors.pureWhite,
              border: Border(top: BorderSide(color: AppColors.warmBeige)),
            ),
            child: ResponsiveCenter(
              maxWidth: 580,
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      ExploreFilterResult(
                        filters: _filters,
                        sortOption: _sort,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Text(
                    'Apply Filters',
                    style: TextStyle(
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
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.card(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
