import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/services/comment_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/comment_model.dart';

class CommentsSection extends StatefulWidget {
  final String targetSlug;
  final String targetType;
  final ValueChanged<int>? onCommentCountChanged;

  const CommentsSection({
    super.key,
    required this.targetSlug,
    required this.targetType,
    this.onCommentCountChanged,
  });

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _EditCommentSheet extends StatefulWidget {
  final String initialValue;

  const _EditCommentSheet({required this.initialValue});

  @override
  State<_EditCommentSheet> createState() => _EditCommentSheetState();
}

class _EditCommentSheetState extends State<_EditCommentSheet> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.82),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.paddingXL,
            AppSizes.paddingL,
            AppSizes.paddingXL,
            AppSizes.paddingXL,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXL),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.paddingXL),
                const Text(
                  'Edit comment',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingM),
                TextField(
                  controller: controller,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 500,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Update your comment...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.paddingM),
                FilledButton.icon(
                  onPressed: () {
                    final value = controller.text.trim();
                    if (value.isEmpty) return;
                    Navigator.pop(context, value);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save'),
                ),
                const SizedBox(height: AppSizes.paddingS),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CommentsSectionState extends State<CommentsSection> {
  final CommentService commentService = const CommentService();
  final TextEditingController controller = TextEditingController();
  StreamSubscription<AuthState>? authSubscription;

  List<CommentModel> comments = const [];
  User? user;
  bool loading = true;
  bool sending = false;
  CommentModel? replyingTo;
  final Set<String> expandedReplyIds = {};
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    user = commentService.currentUser;
    _loadComments();
    authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) {
      if (!mounted) return;
      setState(() {
        user = data.session?.user;
      });
    });
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final items = await commentService.fetchComments(
        targetSlug: widget.targetSlug,
        targetType: widget.targetType,
      );
      if (!mounted) return;
      setState(() {
        comments = items;
      });
      _notifyCommentCount();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> _sendComment() async {
    if (sending) return;

    final content = controller.text.trim();
    if (content.isEmpty) {
      _showMessage('Comment cannot be empty.');
      return;
    }

    setState(() {
      sending = true;
    });

    try {
      final item = await commentService.addComment(
        targetSlug: widget.targetSlug,
        targetType: widget.targetType,
        content: content,
        parentId: replyingTo?.id,
      );
      if (!mounted) return;
      controller.clear();
      setState(() {
        replyingTo = null;
        comments = [item, ...comments];
        if (item.parentId != null) {
          expandedReplyIds.add(item.parentId!);
        }
      });
      _notifyCommentCount();
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Comment failed to send.');
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
        });
      }
    }
  }

  Future<void> _deleteComment(CommentModel item) async {
    final confirmed = await _showDeleteConfirmation();
    if (confirmed != true) return;

    try {
      await commentService.deleteComment(item.id);
      if (!mounted) return;
      setState(() {
        comments = comments
            .where(
              (comment) => comment.id != item.id && comment.parentId != item.id,
            )
            .toList();
        if (replyingTo?.id == item.id) {
          replyingTo = null;
        }
        expandedReplyIds.remove(item.id);
      });
      _notifyCommentCount();
      _showMessage('Comment deleted.');
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Comment failed to delete.');
    }
  }

  Future<void> _editComment(CommentModel item) async {
    final content = await _showEditCommentSheet(item);
    if (content == null) return;

    try {
      final updated = await commentService.updateComment(
        id: item.id,
        content: content,
      );
      if (!mounted) return;
      setState(() {
        comments = comments
            .map((comment) => comment.id == updated.id ? updated : comment)
            .toList();
      });
      _showMessage('Comment updated.');
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Comment failed to update.');
    }
  }

  Future<String?> _showEditCommentSheet(CommentModel item) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditCommentSheet(initialValue: item.content),
    );
  }

  void _notifyCommentCount() {
    widget.onCommentCountChanged?.call(comments.length);
  }

  Future<bool?> _showDeleteConfirmation() {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.paddingXL,
            AppSizes.paddingL,
            AppSizes.paddingXL,
            AppSizes.paddingXL,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXL),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              const Text(
                'Delete comment?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingS),
              const Text(
                'This comment will be removed permanently.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete'),
              ),
              const SizedBox(height: AppSizes.paddingS),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;
    final parentComments = comments
        .where((comment) => comment.parentId == null)
        .toList(growable: false);
    final repliesByParent = <String, List<CommentModel>>{};
    for (final comment in comments) {
      final parentId = comment.parentId;
      if (parentId == null) continue;
      (repliesByParent[parentId] ??= <CommentModel>[]).add(comment);
    }
    for (final entry in repliesByParent.entries) {
      entry.value.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.paddingXL - 4,
          AppSizes.paddingL,
          AppSizes.paddingXL - 4,
          AppSizes.paddingL,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Comments',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${parentComments.length}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingM),
            Expanded(
              child: _commentsBody(parentComments, repliesByParent, currentUser),
            ),
            const SizedBox(height: AppSizes.paddingM),
            if (currentUser == null) _loginNotice() else _commentInput(),
          ],
        ),
      ),
    );
  }

  Widget _commentsBody(
    List<CommentModel> parentComments,
    Map<String, List<CommentModel>> repliesByParent,
    User? currentUser,
  ) {
    if (loading) return _statusBox('Loading comments...');
    if (errorMessage != null) {
      return _statusBox(errorMessage!, action: _loadComments);
    }
    if (parentComments.isEmpty) return _statusBox('No comments yet.');

    return ListView.builder(
      padding: EdgeInsets.zero,
      physics: const BouncingScrollPhysics(),
      itemCount: parentComments.length,
      itemBuilder: (context, index) {
        final comment = parentComments[index];
        return _commentThread(
          comment,
          replies: repliesByParent[comment.id] ?? const [],
          canDelete: currentUser?.id == comment.userId,
          signedIn: currentUser != null,
        );
      },
    );
  }

  Widget _loginNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingL),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'Login to write a comment.',
        style: TextStyle(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _commentInput() {
    final replyTarget = replyingTo;

    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (replyTarget != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSizes.paddingS),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.paddingS,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppSizes.radiusM),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Replying to ${_commentName(replyTarget)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              replyingTo = null;
                            });
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 500,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: replyTarget == null
                        ? 'Write a comment...'
                        : 'Write a reply...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    counterText: '',
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.paddingS),
          IconButton.filled(
            onPressed: sending ? null : _sendComment,
            icon: Icon(
              sending ? Icons.hourglass_top_rounded : Icons.send_rounded,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
              disabledBackgroundColor: AppColors.surfaceAlt,
              disabledForegroundColor: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentThread(
    CommentModel comment, {
    required List<CommentModel> replies,
    required bool canDelete,
    required bool signedIn,
  }) {
    final expanded = expandedReplyIds.contains(comment.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _commentItem(
          comment,
          canDelete: canDelete,
          canReply: signedIn,
          isReply: false,
          compactBottom: replies.isNotEmpty,
        ),
        if (replies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppSizes.paddingXL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _replyToggle(
                  count: replies.length,
                  expanded: expanded,
                  onTap: () {
                    setState(() {
                      if (expanded) {
                        expandedReplyIds.remove(comment.id);
                      } else {
                        expandedReplyIds.add(comment.id);
                      }
                    });
                  },
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    children: [
                      for (final reply in replies)
                        _commentItem(
                          reply,
                          canDelete: user?.id == reply.userId,
                          canReply: false,
                          isReply: true,
                          compactBottom: reply != replies.last,
                        ),
                    ],
                  ),
                  crossFadeState: expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 180),
                  sizeCurve: Curves.easeOut,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _replyToggle({
    required int count,
    required bool expanded,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(
          bottom: AppSizes.paddingM,
          left: AppSizes.paddingS,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 1,
              color: AppColors.border,
            ),
            const SizedBox(width: AppSizes.paddingS),
            Text(
              expanded ? 'Hide replies' : 'View $count replies',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _commentItem(
    CommentModel comment, {
    required bool canDelete,
    required bool canReply,
    required bool isReply,
    bool compactBottom = false,
  }) {
    final name = _commentName(comment);

    return Padding(
      padding: EdgeInsets.only(
        bottom: compactBottom ? AppSizes.paddingS : AppSizes.paddingL,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatar(comment, name, size: isReply ? 34 : 42),
          SizedBox(width: isReply ? AppSizes.paddingS + 2 : AppSizes.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(
                    isReply ? AppSizes.paddingM : AppSizes.paddingM + 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          _levelBadge(comment.authorLevel),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        comment.content,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.45,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.paddingS),
                Row(
                  children: [
                    Text(
                      _timeLabel(comment.createdAt),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (canReply) ...[
                      const SizedBox(width: AppSizes.paddingM),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            replyingTo = comment;
                          });
                        },
                        child: const Text(
                          'Reply',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                    if (canDelete) ...[
                      const SizedBox(width: AppSizes.paddingM),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _editComment(comment),
                        child: const Text(
                          'Edit',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.paddingM),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _deleteComment(comment),
                        child: const Text(
                          'Delete',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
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
    );
  }

  Widget _avatar(CommentModel comment, String name, {required double size}) {
    if (comment.avatarUrl.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Image.network(
          comment.avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _avatarFallback(name, size: size),
        ),
      );
    }

    return _avatarFallback(name, size: size);
  }

  Widget _avatarFallback(String name, {required double size}) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        _initial(name),
        style: TextStyle(
          color: AppColors.primary,
          fontSize: size <= 34 ? 12 : 14,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _levelBadge(int level) {
    final color = _levelBadgeColor(level);

    return Text(
      'Lv $level',
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Color _levelBadgeColor(int level) {
    if (level >= 20) return const Color(0xFFF4C542);
    if (level >= 10) return AppColors.primary;
    if (level >= 5) return const Color(0xFF53D17D);
    return AppColors.textMuted;
  }

  Widget _statusBox(String message, {VoidCallback? action}) {
    return GestureDetector(
      onTap: action,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSizes.paddingL + 2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusL - 2),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

String _commentName(CommentModel comment) {
  final displayName = comment.displayName.trim();
  if (displayName.isNotEmpty) return displayName;

  final username = comment.username.trim();
  if (username.isNotEmpty) return username;

  return 'User';
}

String _initial(String value) {
  final source = value.trim();
  if (source.isEmpty) return 'U';
  return source.characters.first.toUpperCase();
}

String _timeLabel(DateTime value) {
  final now = DateTime.now();
  final difference = now.difference(value);

  if (difference.inMinutes < 1) return 'now';
  if (difference.inHours < 1) return '${difference.inMinutes}m';
  if (difference.inDays < 1) return '${difference.inHours}h';
  if (difference.inDays < 7) return '${difference.inDays}d';

  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day/$month/${value.year}';
}
