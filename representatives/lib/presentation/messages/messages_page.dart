import 'dart:async';

import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/messages/conversation_page.dart';
import 'package:parlink_representatives/presentation/messages/conversation_tile.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    MockStore.instance.refreshOfficeCitizenFromServer();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => MockStore.instance.refreshOfficeCitizenFromServer(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final conversations = MockStore.instance.conversations;
        final unread =
            conversations.fold<int>(0, (sum, c) => sum + c.unread);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text('پیام‌های مردم'),
            actions: [
              if (unread > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Center(
                    child: Text(
                      'خوانده‌نشده',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
            ],
          ),
          body: conversations.isEmpty
              ? const EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'هنوز گفتگویی ثبت نشده',
                  subtitle:
                      'وقتی شهروندی برای شما پیامی بفرستد، در اینجا نمایش داده می‌شود.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    return GroupCard(
                      child: ConversationTile(
                        conversation: conversation,
                        tintIndex: index + 1,
                        showDivider: false,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ConversationPage(
                              conversationId: conversation.id,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
