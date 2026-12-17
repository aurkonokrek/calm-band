import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../data/repositories/supabase_connections_repository.dart';

/// Connections & User Discovery screen supporting search by username or
/// Calm Band ID, incoming/outgoing requests, and accepted connections.
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  final _searchController = TextEditingController();
  List<PublicUserSummary> _searchResults = const [];
  List<String> _connectedIds = const [];
  List<ConnectionRequestItem> _pendingRequests = const [];
  bool _isSearching = false;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final repo = ref.read(supabaseConnectionsRepositoryProvider);
    final userId = ref.read(authenticatedUserIdProvider);
    if (repo == null || userId == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        repo.fetchConnectedUserIds(userId),
        repo.fetchPendingRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _connectedIds = results[0] as List<String>;
        _pendingRequests = results[1] as List<ConnectionRequestItem>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error =
            'Unable to load connections. Check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _search(String query) async {
    final repo = ref.read(supabaseConnectionsRepositoryProvider);
    if (repo == null || query.trim().length < 2) {
      setState(() => _searchResults = const []);
      return;
    }
    setState(() {
      _isSearching = true;
      _error = null;
    });
    try {
      final users = await repo.searchUsers(query);
      if (!mounted) return;
      setState(() => _searchResults = users);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'Search could not be completed. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _sendRequest(String recipientId) async {
    final repo = ref.read(supabaseConnectionsRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.sendRequest(recipientId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Connection request sent. You'll be notified when they respond.",
          ),
        ),
      );
      await _refresh();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not send request. A request may already be pending.',
          ),
        ),
      );
    }
  }

  Future<void> _respond(String requestId, String action) async {
    final repo = ref.read(supabaseConnectionsRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.respondRequest(requestId: requestId, action: action);
      if (!mounted) return;
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Action failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authenticatedUserIdProvider);
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Connections')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sign in with a Calm Band account to search users and manage connections.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final incoming = _pendingRequests
        .where((r) => r.recipientId == userId)
        .toList();
    final outgoing = _pendingRequests
        .where((r) => r.requesterId == userId)
        .toList();

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Connections'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Connected (${_connectedIds.length})'),
              const Tab(text: 'Find People'),
              Tab(text: 'Incoming (${incoming.length})'),
              Tab(text: 'Sent (${outgoing.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Connect with people you trust using their @username or Calm Band ID.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (_error != null)
              MaterialBanner(
                content: Text(_error!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _error = null),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            Expanded(
              child: TabBarView(
                children: [
                  _connectedIds.isEmpty
                      ? const Center(
                          child: Text(
                            'No connected accounts yet. Use Find People to connect.',
                          ),
                        )
                      : ListView.builder(
                          itemCount: _connectedIds.length,
                          itemBuilder: (context, index) {
                            final otherId = _connectedIds[index];
                            return ListTile(
                              leading: const Icon(Icons.link),
                              title: Text('Connected User'),
                              subtitle: Text(otherId),
                              trailing: IconButton(
                                tooltip: 'Remove Connection',
                                icon: const Icon(Icons.link_off),
                                onPressed: () async {
                                  final repo = ref.read(
                                    supabaseConnectionsRepositoryProvider,
                                  );
                                  if (repo == null) return;
                                  await repo.removeConnection(
                                    currentUserId: userId,
                                    otherUserId: otherId,
                                  );
                                  await _refresh();
                                },
                              ),
                            );
                          },
                        ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search by @username or CB-ID',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.search),
                              onPressed: () => _search(_searchController.text),
                            ),
                          ),
                          onSubmitted: _search,
                        ),
                      ),
                      if (_isSearching) const LinearProgressIndicator(),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final u = _searchResults[index];
                            final isConnected = _connectedIds.contains(u.id);
                            return ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(u.displayName),
                              subtitle: Text(
                                '${u.username != null ? '@${u.username}' : 'No username'} • ${u.calmbandId ?? ''}',
                              ),
                              trailing: isConnected
                                  ? const Chip(label: Text('Connected'))
                                  : FilledButton(
                                      onPressed: () => _sendRequest(u.id),
                                      child: const Text('Connect'),
                                    ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  incoming.isEmpty
                      ? const Center(child: Text('No incoming requests.'))
                      : ListView.builder(
                          itemCount: incoming.length,
                          itemBuilder: (context, index) {
                            final req = incoming[index];
                            return ListTile(
                              leading: const Icon(Icons.person_add_outlined),
                              title: const Text('Connection Request'),
                              subtitle: Text('From: ${req.requesterId}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () =>
                                        _respond(req.id, 'decline'),
                                    child: const Text('Decline'),
                                  ),
                                  FilledButton(
                                    onPressed: () => _respond(req.id, 'accept'),
                                    child: const Text('Accept'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  outgoing.isEmpty
                      ? const Center(child: Text('No sent requests.'))
                      : ListView.builder(
                          itemCount: outgoing.length,
                          itemBuilder: (context, index) {
                            final req = outgoing[index];
                            return ListTile(
                              leading: const Icon(Icons.hourglass_top_outlined),
                              title: const Text('Pending Request'),
                              subtitle: Text('To: ${req.recipientId}'),
                              trailing: TextButton(
                                onPressed: () => _respond(req.id, 'cancel'),
                                child: const Text('Cancel'),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
