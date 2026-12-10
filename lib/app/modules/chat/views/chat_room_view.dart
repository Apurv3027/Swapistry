import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/swap_model.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/responsive_layout.dart';
import '../../matches/widgets/swap_request_dialog.dart';
import '../controllers/chat_room_controller.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/report_user_dialog.dart';

class ChatRoomView extends GetView<ChatRoomController> {
  const ChatRoomView({super.key});

  Future<void> _openProposeSwapDialog(BuildContext context) async {
    final me = controller.currentUser.value;
    final match = controller.buildMatchPreview();
    if (me == null || match == null) return;

    final draft = await showSwapRequestDialog(
      context,
      currentUser: me,
      match: match,
    );
    if (draft == null) return;

    await controller.proposeSwap(
      match: match,
      skillYouOffer: draft.skillYouOffer,
      skillYouWant: draft.skillYouWant,
      sessionDuration: draft.sessionDuration,
      exchangeType: draft.exchangeType,
      sessionMode: draft.sessionMode,
      message: draft.message,
    );
  }

  void _openImageSourceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.warmBeige,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.royalPlum,
              ),
              title: const Text(
                'Share from Gallery',
                style: TextStyle(
                  color: AppColors.darkPlum,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                controller.sendPickedImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.royalPlum,
              ),
              title: const Text(
                'Take a Photo',
                style: TextStyle(
                  color: AppColors.darkPlum,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                controller.sendPickedImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _openReportDialog(BuildContext context) async {
    final draft = await showReportUserDialog(
      context,
      partnerName: controller.partnerDisplayName,
    );
    if (draft == null) return;

    await controller.submitUserReport(
      reason: draft.reason,
      details: draft.details,
      alsoBlock: draft.alsoBlock,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: Obx(() {
          final isOnline =
              controller.partnerPresence.value?.isRecentlyOnline ?? false;
          final openSwap = controller.openSwapWithPartner;

          return Column(
            children: [
              _buildAppBar(context, isOnline: isOnline, openSwap: openSwap),
              _buildSwapBanner(context, openSwap: openSwap),
              Expanded(
                child: controller.isLoading.value
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.royalPlum,
                        ),
                      )
                    : controller.errorMessage.value.isNotEmpty &&
                            controller.messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                controller.errorMessage.value,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.mutedGrey,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          )
                        : _buildMessagesList(context),
              ),
              if (controller.isPartnerTyping && !controller.isBlocked)
                _buildTypingRow(),
              _buildComposerArea(context),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context, {
    required bool isOnline,
    required SwapModel? openSwap,
  }) {
    final photoUrl = controller.partnerPhotoUrl;
    final name = controller.partnerDisplayName;
    final maxWidth = ResponsiveBreakpoints.contentMaxWidth(
      MediaQuery.sizeOf(context).width,
      phoneMax: 640,
      tabletMax: 840,
      desktopMax: 920,
    );

    return Container(
      color: AppColors.royalPlum,
      child: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
            child: Row(
            children: [
              IconButton(
                onPressed: () => Get.back<void>(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.pureWhite,
                  size: 20,
                ),
              ),
              Stack(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.paleLavender,
                    backgroundImage:
                        photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: photoUrl.isEmpty
                        ? const Icon(
                            Icons.person_outline,
                            color: AppColors.royalPlum,
                            size: 20,
                          )
                        : null,
                  ),
                  if (isOnline && !controller.isBlocked)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.sageGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.royalPlum,
                            width: 1.8,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.pureWhite,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      controller.headerStatusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: controller.isPartnerTyping
                            ? AppColors.champagneGold
                            : isOnline
                                ? AppColors.champagneGold
                                : AppColors.paleLavender,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (openSwap == null && !controller.isBlocked)
                IconButton(
                  tooltip: 'Propose Swap',
                  onPressed: () => _openProposeSwapDialog(context),
                  icon: const Icon(
                    Icons.swap_horizontal_circle_outlined,
                    color: AppColors.champagneGold,
                  ),
                ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.pureWhite,
                ),
                color: AppColors.pureWhite,
                onSelected: (value) {
                  if (value == 'swap') {
                    _openProposeSwapDialog(context);
                  } else if (value == 'block') {
                    controller.toggleBlockUser();
                  } else if (value == 'report') {
                    _openReportDialog(context);
                  }
                },
                itemBuilder: (_) => [
                  if (openSwap == null && !controller.isBlocked)
                    const PopupMenuItem(
                      value: 'swap',
                      child: Row(
                        children: [
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 18,
                            color: AppColors.royalPlum,
                          ),
                          SizedBox(width: 10),
                          Text('Propose Swap'),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(
                          controller.isBlockedByMe
                              ? Icons.lock_open_rounded
                              : Icons.block_rounded,
                          size: 18,
                          color: controller.isBlockedByMe
                              ? AppColors.sageGreen
                              : AppColors.terracotta,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          controller.isBlockedByMe
                              ? 'Unblock User'
                              : 'Block User',
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          size: 18,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 10),
                        Text('Report User'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildSwapBanner(
    BuildContext context, {
    required SwapModel? openSwap,
  }) {
    final myUid = controller.myUid;
    final maxWidth = ResponsiveBreakpoints.contentMaxWidth(
      MediaQuery.sizeOf(context).width,
      phoneMax: 640,
      tabletMax: 840,
      desktopMax: 920,
    );

    if (openSwap != null && openSwap.isConfirmedActive) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.sageGreen.withValues(alpha: 0.16),
          border: const Border(bottom: BorderSide(color: AppColors.warmBeige)),
        ),
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.sageGreen,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${openSwap.statusLabel}: ${openSwap.exchangeHeadline(myUid)}',
                      style: const TextStyle(
                        color: AppColors.darkPlum,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Session Calendar',
                    onPressed: () => Get.toNamed(AppRoutes.sessions),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 34),
                    icon: const Icon(
                      Icons.calendar_month_rounded,
                      size: 19,
                      color: AppColors.royalPlum,
                    ),
                  ),
                  const SizedBox(width: 4),
                  OutlinedButton(
                    onPressed: () => Get.toNamed(AppRoutes.swaps),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Manage', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (openSwap != null && openSwap.isIncomingFor(myUid)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: AppColors.paleLavender,
          border: Border(bottom: BorderSide(color: AppColors.warmBeige)),
        ),
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Incoming: ${openSwap.exchangeHeadline(myUid)}',
              style: const TextStyle(
                color: AppColors.darkPlum,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: controller.isSwapBusy.value
                      ? null
                      : () => controller.declineSwap(openSwap),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Decline', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: controller.isSwapBusy.value
                      ? null
                      : () => controller.acceptSwap(openSwap),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Accept', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
          ),
        ),
      );
    }

    if (openSwap != null && openSwap.isOutgoingFor(myUid)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.champagneGold.withValues(alpha: 0.22),
          border: const Border(bottom: BorderSide(color: AppColors.warmBeige)),
        ),
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: Row(
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                color: AppColors.darkPlum,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sent: ${openSwap.exchangeHeadline(myUid)} · Waiting acceptance',
                  style: const TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.isBlocked) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: const BoxDecoration(
        color: AppColors.pureWhite,
        border: Border(bottom: BorderSide(color: AppColors.warmBeige)),
      ),
      child: ResponsiveCenter(
        maxWidth: maxWidth,
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  color: AppColors.royalPlum,
                  size: 16,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Discuss learning goals, then propose a swap.',
                    style: TextStyle(
                      color: AppColors.mutedGrey,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            ElevatedButton(
              onPressed: () => _openProposeSwapDialog(context),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text(
                'Propose Swap',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList(BuildContext context) {
    final list = controller.messages;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = ResponsiveBreakpoints.contentMaxWidth(
      screenWidth,
      phoneMax: 640,
      tabletMax: 840,
      desktopMax: 920,
    );
    final sidePad = screenWidth > maxWidth
        ? ((screenWidth - maxWidth) / 2) + 14
        : 14.0;

    if (list.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ResponsiveCenter(
            maxWidth: 460,
            child: Container(
            padding: const EdgeInsets.all(20),
            decoration: AppDecorations.card(radius: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.waving_hand_outlined,
                  color: AppColors.royalPlum,
                  size: 30,
                ),
                const SizedBox(height: 10),
                Text(
                  'Say hello to ${controller.partnerDisplayName}!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Discuss skill levels, schedule, and session format before confirming a swap.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.mutedGrey,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      );
    }

    return ListView.builder(
      reverse: true,
      padding: EdgeInsets.fromLTRB(sidePad, 14, sidePad, 12),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final msg = list[index];
        final olderMsg = index + 1 < list.length ? list[index + 1] : null;
        final showDayDivider =
            olderMsg == null || !_isSameDay(msg.createdAt, olderMsg.createdAt);

        final linkedSwap = controller.swapById(msg.swapId);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showDayDivider && msg.createdAt != null)
              _buildDayDivider(msg.createdAt!),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChatMessageBubble(
                message: msg,
                myUid: controller.myUid,
                linkedSwap: linkedSwap,
                isSwapBusy: controller.isSwapBusy.value,
                onAcceptSwap: linkedSwap != null
                    ? () => controller.acceptSwap(linkedSwap)
                    : null,
                onDeclineSwap: linkedSwap != null
                    ? () => controller.declineSwap(linkedSwap)
                    : null,
                onCancelSwap: linkedSwap != null
                    ? () => controller.cancelSwap(linkedSwap)
                    : null,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDayDivider(DateTime dt) {
    final now = DateTime.now();
    final String label;
    if (_isSameDay(dt, now)) {
      label = 'Today';
    } else if (_isSameDay(dt, now.subtract(const Duration(days: 1)))) {
      label = 'Yesterday';
    } else {
      label = '${dt.day}/${dt.month}/${dt.year}';
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.paleLavender.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.darkPlum,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTypingRow() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Text(
        '${controller.partnerDisplayName} is typing...',
        style: const TextStyle(
          color: AppColors.mutedPlum,
          fontSize: 12,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildComposerArea(BuildContext context) {
    final maxWidth = ResponsiveBreakpoints.contentMaxWidth(
      MediaQuery.sizeOf(context).width,
      phoneMax: 640,
      tabletMax: 840,
      desktopMax: 920,
    );
    if (controller.isBlocked) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          border: Border(top: BorderSide(color: AppColors.warmBeige)),
        ),
        child: SafeArea(
          top: false,
          child: ResponsiveCenter(
            maxWidth: maxWidth,
            child: Row(
            children: [
              const Icon(
                Icons.block_rounded,
                color: AppColors.terracotta,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  controller.isBlockedByMe
                      ? 'You blocked ${controller.partnerDisplayName}.'
                      : 'Messaging is disabled in this conversation.',
                  style: const TextStyle(
                    color: AppColors.darkPlum,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (controller.isBlockedByMe)
                TextButton(
                  onPressed: controller.toggleBlockUser,
                  child: const Text('Unblock'),
                ),
            ],
          ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: const BoxDecoration(
        color: AppColors.pureWhite,
        border: Border(top: BorderSide(color: AppColors.warmBeige)),
      ),
      child: SafeArea(
        top: false,
        child: ResponsiveCenter(
          maxWidth: maxWidth,
          child: Row(
          children: [
            if (controller.isUploadingImage.value)
              const Padding(
                padding: EdgeInsets.all(10),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.royalPlum,
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Share Image',
                onPressed: () => _openImageSourceSheet(context),
                icon: const Icon(
                  Icons.image_outlined,
                  color: AppColors.royalPlum,
                ),
              ),
            Expanded(
              child: TextField(
                controller: controller.textController,
                onChanged: controller.onInputChanged,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                style: const TextStyle(
                  color: AppColors.darkPlum,
                  fontSize: 14.5,
                ),
                decoration: InputDecoration(
                  hintText: 'Write a message...',
                  filled: true,
                  fillColor: AppColors.softIvory,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.warmBeige),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.warmBeige),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppColors.royalPlum),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.royalPlum,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: controller.sendTextMessage,
                child: const Padding(
                  padding: EdgeInsets.all(11),
                  child: Icon(
                    Icons.send_rounded,
                    color: AppColors.pureWhite,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
