import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../data/repositories/supabase_connections_repository.dart';
import '../../../../data/repositories/supabase_messaging_repository.dart';

/// Displays active direct and emergency conversations and lets authenticated
/// users start a chat with any accepted connection.
class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  Future<List<ConversationSummary>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final repo = ref.read(supabaseMessagingRepositoryProvider);
    if (repo != null) {
      _future = repo.fetchConversations();
    }
  }

  Future<void> _startNewChat() async {
    final connRepo = ref.read(supabaseConnectionsRepositoryProvider);
    final msgRepo = ref.read(supabaseMessagingRepositoryProvider);
    final userId = ref.read(authenticatedUserIdProvider);
    if (connRepo == null || msgRepo == null || userId == null) return;

    try {
      final connected = await connRepo.fetchConnectedProfiles(userId);
      if (!mounted) return;
      if (connected.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Connect with someone first to start messaging.'),
          ),
        );
        return;
      }

      final selected = await showDialog<PublicUserSummary>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Start Conversation'),
          children: connected
              .map(
                (u) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(u),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(u.displayName),
                    subtitle: Text(
                      u.username != null
                          ? '@${u.username}'
                          : (u.calmbandId ?? ''),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      );
      if (selected == null || !mounted) return;

      final convId = await msgRepo.getOrCreateDirectConversation(selected.id);
      if (!mounted) return;
      await Navigator.of(context).pushNamed(
        RouteNames.chat,
        arguments: <String, dynamic>{
          'conversationId': convId,
          'title': selected.displayName,
          'isEmergency': false,
        },
      );
      setState(_reload);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to start a conversation right now.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authenticatedUserIdProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          if (userId != null)
            IconButton(
              tooltip: 'New Message',
              onPressed: _startNewChat,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: userId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Sign in with a Calm Band account to message your connected contacts.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : FutureBuilder<List<ConversationSummary>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load conversations right now.'),
                  );
                }
                final items = snapshot.data ?? const <ConversationSummary>[];
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('No conversations yet.'),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _startNewChat,
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('Start a Conversation'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final conv = items[index];
                    return ListTile(
                      leading: Icon(
                        conv.isEmergency
                            ? Icons.emergency_outlined
                            : Icons.chat_bubble_outline,
                        color: conv.isEmergency
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                      title: Text(
                        conv.isEmergency
                            ? 'Emergency Conversation'
                            : 'Direct Conversation',
                      ),
                      subtitle: Text(
                        conv.lastMessage != null
                            ? (conv.isEmergency
                                  ? 'Emergency: ${conv.lastMessage}'
                                  : conv.lastMessage!)
                            : (conv.isEmergency
                                  ? 'Linked to alert ${conv.alertId ?? ''}'
                                  : 'No messages yet'),
                      ),
                      onTap: () => Navigator.of(context).pushNamed(
                        RouteNames.chat,
                        arguments: <String, dynamic>{
                          'conversationId': conv.id,
                          'title': conv.isEmergency
                              ? 'Emergency Chat'
                              : 'Messages',
                          'isEmergency': conv.isEmergency,
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
