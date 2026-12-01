import 'package:flutter/material.dart';

import '../../../core/constants/skill_catalog.dart';
import '../../../core/theme/app_colors.dart';

class SkillSuggestionDraft {
  const SkillSuggestionDraft({
    required this.name,
    required this.category,
    required this.description,
  });

  final String name;
  final String category;
  final String description;
}

Future<SkillSuggestionDraft?> showSuggestSkillDialog(
  BuildContext context, {
  String initialName = '',
  String initialCategory = 'Programming',
  List<String> categoryOptions = SkillCatalog.allCategoryNames,
}) {
  return showDialog<SkillSuggestionDraft>(
    context: context,
    builder: (dialogContext) => _SuggestSkillDialog(
      initialName: initialName,
      initialCategory: initialCategory,
      categoryOptions: categoryOptions,
    ),
  );
}

class _SuggestSkillDialog extends StatefulWidget {
  const _SuggestSkillDialog({
    required this.initialName,
    required this.initialCategory,
    required this.categoryOptions,
  });

  final String initialName;
  final String initialCategory;
  final List<String> categoryOptions;

  @override
  State<_SuggestSkillDialog> createState() => _SuggestSkillDialogState();
}

class _SuggestSkillDialogState extends State<_SuggestSkillDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final List<String> _categories;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _descriptionController = TextEditingController();
    _categories = widget.categoryOptions.isEmpty
        ? SkillCatalog.allCategoryNames
        : widget.categoryOptions;
    _selectedCategory = _categories.contains(widget.initialCategory)
        ? widget.initialCategory
        : _categories.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Suggest a New Skill'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Can\'t find a skill in our catalog? Suggest it and use it on your profile right away.',
                style: TextStyle(
                  color: AppColors.mutedGrey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Skill Name *',
                  hintText: 'e.g. Pottery, Rust, Public Speaking',
                  prefixIcon: Icon(Icons.auto_awesome_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Skill name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category *',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Short Description (Optional)',
                  hintText: 'What does this skill cover?',
                  prefixIcon: Icon(Icons.notes_rounded),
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
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(
                SkillSuggestionDraft(
                  name: _nameController.text.trim(),
                  category: _selectedCategory,
                  description: _descriptionController.text.trim(),
                ),
              );
            }
          },
          child: const Text('Suggest Skill'),
        ),
      ],
    );
  }
}
