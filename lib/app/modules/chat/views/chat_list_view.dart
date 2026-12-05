import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/chat_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/responsive_layout.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/chat_list_controller.dart';

class ChatListView extends GetView<ChatListController> {
  const ChatListView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);
    final isCompact = screenWidth < ResponsiveBreakpoints.compactPhone;

    final content = AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Column(
        children: [
          _buildHeader(context, horizontalPad: horizontalPad, isCompact: isCompact),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.royalPlum),
                );
              }

              final items = controller.filteredConversations;

              return RefreshIndicator(
                onRefresh: controller.refreshChats,
                color: AppColors.royalPlum,
                backgroundColor: AppColors.pureWhite,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    16,
                    horizontalPad,
                    24,
                  ),
                  children: [
                    ResponsiveCenter(
                      maxWidth: 820,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSearchBar(),
                          const SizedBox(height: 14),
                          if (controller.errorMessage.value.isNotEmpty &&
                              items.isEmpty)
                            _buildEmptyStateCard(
                              icon: Icons.lock_outline_rounded,
                              title: 'Permissions Required',
                              body: controller.errorMessage.value,
                              primaryLabel: 'Retry',
                              onPrimary: controller.refreshChats,
                            )
                          else if (items.isEmpty)
                            _buildEmptyStateCard(
                              icon: Icons.chat_bubble_outline_rounded,
                              title: controller.searchQuery.value.trim().isEmpty
                                  ? 'No conversations yet'
                                  : 'No matching chats',
                              body: controller.searchQuery.value.trim().isEmpty
                                  ? 'Discover a skill partner in Explore or Smart Matches and tap Chat to Swap to start messaging.'
                                  : 'Try searching by another partner name or clear your search filter.',
                              primaryLabel: 'Explore Partners',
                              onPrimary: () {
                                if (Get.isRegistered<DashboardController>()) {
                                  Get.find<DashboardController>().setTab(0);
                                } else {
                                  Get.toNamed(AppRoutes.explore);
                                }
                              },
                            )
                          else
                            ...items.map(
                              (conv) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _ConversationTile(
                                  conversation: conv,
                                  myUid: controller.myUid,
                                  presence: controller.presenceFor(
                                    conv.partnerUid(controller.myUid),
                                  ),
                                  onTap: () => controller.openConversation(conv),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );

    if (embedded) {
      return Material(
        color: AppColors.scaffoldBackground,
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: content,
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required double horizontalPad,
    required bool isCompact,
  }) {
    return Container(
      color: AppColors.royalPlum,
      child: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 820,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              12,
              horizontalPad,
              14,
            ),
            child: Row(
              children: [
                if (!embedded && Navigator.of(context).canPop()) ...[
                  IconButton(
                    onPressed: () => Get.back<void>(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.pureWhite,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Messages',
                        style: TextStyle(
                          color: AppColors.pureWhite,
                          fontSize: isCompact ? 20 : 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Discuss learning goals & confirm skill swaps',
                        style: TextStyle(
                          color: AppColors.paleLavender,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: AppDecorations.card(radius: 16),
      child: TextField(
        onChanged: controller.updateSearchQuery,
        style: const TextStyle(color: AppColors.darkPlum, fontSize: 14),
        decoration: const InputDecoration(
          hintText: 'Search conversations...',
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.mutedGrey),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildEmptyStateCard({
    required IconData icon,
    required String title,
    required String body,
    required String primaryLabel,
    required VoidCallback onPrimary,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.card(radius: 22),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.paleLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: AppColors.royalPlum),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.darkPlum,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGrey,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onPrimary,
            child: Text(primaryLabel),
          ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.myUid,
    required this.presence,
    required this.onTap,
  });

  final ConversationModel conversation;
  final String myUid;
  final UserPresenceModel? presence;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = conversation.partnerName(myUid);
    final photoUrl = conversation.partnerPhotoUrl(myUid);
    final unread = conversation.unreadCountFor(myUid);
    final isTyping = conversation.isPartnerTyping(myUid);
    final isOnline = presence?.isRecentlyOnline ?? false;
    final isBlocked = conversation.isBlocked;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppDecorations.card(radius: 20, withShadow: unread > 0),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: AppColors.paleLavender,
                    backgroundImage:
                        photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: photoUrl.isEmpty
                        ? const Icon(
                            Icons.person_outline,
                            color: AppColors.royalPlum,
                          )
                        : null,
                  ),
                  if (isOnline && !isBlocked)
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.sageGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.pureWhite,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.darkPlum,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTimestamp(conversation.lastMessageAt),
                          style: TextStyle(
                            color: unread > 0
                                ? AppColors.royalPlum
                                : AppColors.mutedGrey,
                            fontSize: 11.5,
                            fontWeight:
                                unread > 0 ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isBlocked
                                ? 'Conversation blocked'
                                : isTyping
                                    ? 'Typing...'
                                    : conversation.lastMessagePreview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isBlocked
                                  ? AppColors.terracotta
                                  : isTyping
                                      ? AppColors.royalPlum
                                      : unread > 0
                                          ? AppColors.darkPlum
                                          : AppColors.mutedGrey,
                              fontSize: 13,
                              fontWeight: (isTyping || unread > 0)
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              fontStyle: isTyping
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ),
                        if (unread > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.royalPlum,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$unread',
                              style: const TextStyle(
                                color: AppColors.pureWhite,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final sameDay =
        now.year == dt.year && now.month == dt.month && now.day == dt.day;
    if (sameDay) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (yesterday.year == dt.year &&
        yesterday.month == dt.month &&
        yesterday.day == dt.day) {
      return 'Yesterday';
    }
    return '${dt.day}/${dt.month}';
  }
}
