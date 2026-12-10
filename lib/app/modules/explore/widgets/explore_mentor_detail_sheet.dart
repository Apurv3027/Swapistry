import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/responsive_layout.dart';
import '../../../widgets/skill_pill_chip.dart';
import '../../chat/controllers/chat_list_controller.dart';
import '../../skills/widgets/skill_detail_card.dart';
import '../models/explore_models.dart';

Future<void> showExploreMentorDetailSheet(
  BuildContext context, {
  required ExploreCandidate candidate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: ResponsiveBreakpoints.sheetConstraints(640),
    backgroundColor: AppColors.scaffoldBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _ExploreMentorDetailSheet(candidate: candidate),
  );
}

class _ExploreMentorDetailSheet extends StatelessWidget {
  const _ExploreMentorDetailSheet({required this.candidate});

  final ExploreCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final user = candidate.user;
    final stats = user.statistics;
    final sheetHeight = ResponsiveBreakpoints.adaptiveSheetHeight(
      context,
      ratio: 0.85,
      maxHeight: 760,
    );

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: ResponsiveCenter(
              maxWidth: 600,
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
                          'Skill Partner Profile',
                          style: TextStyle(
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
                maxWidth: 600,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.royalPlum, AppColors.mutedPlum],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.champagneGold,
                                width: 2,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 30,
                              backgroundColor: AppColors.paleLavender,
                              backgroundImage: user.profileImageUrl.isNotEmpty
                                  ? NetworkImage(user.profileImageUrl)
                                  : null,
                              child: user.profileImageUrl.isEmpty
                                  ? const Icon(
                                      Icons.person_outline,
                                      size: 28,
                                      color: AppColors.royalPlum,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName.isNotEmpty
                                      ? user.fullName
                                      : 'Swapistry Mentor',
                                  style: const TextStyle(
                                    color: AppColors.pureWhite,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  candidate.distanceLabel.isNotEmpty
                                      ? candidate.distanceLabel
                                      : user.roleLabel,
                                  style: const TextStyle(
                                    color: AppColors.paleLavender,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: AppColors.champagneGold,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${stats.formattedRating} (${stats.ratingCount} reviews) · ${stats.totalSessionsCompleted} sessions',
                                      style: const TextStyle(
                                        color: AppColors.pureWhite,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (user.bio.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppDecorations.card(radius: 18),
                        child: Text(
                          user.bio,
                          style: const TextStyle(
                            color: AppColors.darkPlum,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                    if (candidate.teachingSkills.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Skills They Teach',
                        style: TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...candidate.teachingSkills.map(
                        (skill) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SkillDetailCard(
                            skill: skill,
                            isTeaching: true,
                          ),
                        ),
                      ),
                    ],
                    if (candidate.learningSkills.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Skills They Want to Learn',
                        style: TextStyle(
                          color: AppColors.darkPlum,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: candidate.learningSkills
                            .map(
                              (skill) => SkillPillChip(
                                label: skill.name,
                                subtitle: skill.experience,
                              ),
                            )
                            .toList(),
                      ),
                    ],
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
              maxWidth: 600,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    final chatList = Get.isRegistered<ChatListController>()
                        ? Get.find<ChatListController>()
                        : Get.put<ChatListController>(ChatListController());
                    chatList.openChatWithUser(user);
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                  label: const Text('Chat to Swap'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
