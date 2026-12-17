import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../data/repositories/supabase_connections_repository.dart';
import '../../../../domain/entities/emergency_contact.dart';

/// Dialog allowing an authenticated Wearer to designate an accepted
/// Calm Band connection as an Emergency Contact with alert preferences.
class ConnectedUserPickerDialog extends ConsumerStatefulWidget {
  const ConnectedUserPickerDialog({super.key});

  @override
  ConsumerState<ConnectedUserPickerDialog> createState() =>
      _ConnectedUserPickerDialogState();
}

class _ConnectedUserPickerDialogState
    extends ConsumerState<ConnectedUserPickerDialog> {
  Future<List<PublicUserSummary>>? _future;
  PublicUserSummary? _selected;
  bool _isPrimary = false;
  bool _manualSos = true;
  bool _autoPanic = true;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(supabaseConnectionsRepositoryProvider);
    final userId = ref.read(authenticatedUserIdProvider);
    if (repo != null && userId != null) {
      _future = repo.fetchConnectedProfiles(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Connected Account'),
      content: SizedBox(
        width: 420,
        child: FutureBuilder<List<PublicUserSummary>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return const Text(
                'Unable to load your connections right now. Check your connection and try again.',
              );
            }
            final users = snapshot.data ?? const <PublicUserSummary>[];
            if (users.isEmpty) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'No connected Calm Band accounts yet. Connect with someone first.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(RouteNames.connections);
                    },
                    child: const Text('Open Connections'),
                  ),
                ],
              );
            }

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'A connection is someone you know. An Emergency Contact is authorized to receive your emergency alerts.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  ...users.map((u) {
                    final selected = _selected?.id == u.id;
                    return ListTile(
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(u.displayName),
                      subtitle: Text(
                        '${u.username != null ? '@${u.username}' : ''} ${u.calmbandId ?? ''}'
                            .trim(),
                      ),
                      onTap: () => setState(() => _selected = u),
                    );
                  }),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Primary Contact'),
                    value: _isPrimary,
                    onChanged: (v) => setState(() => _isPrimary = v),
                  ),
                  SwitchListTile(
                    title: const Text('Receive Manual SOS'),
                    value: _manualSos,
                    onChanged: (v) => setState(() => _manualSos = v),
                  ),
                  SwitchListTile(
                    title: const Text('Receive Automatic Panic Alerts'),
                    value: _autoPanic,
                    onChanged: (v) => setState(() => _autoPanic = v),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () {
                  final u = _selected!;
                  Navigator.of(context).pop(
                    EmergencyContact(
                      id: 'ec-${DateTime.now().microsecondsSinceEpoch}',
                      name: u.displayName,
                      phoneNumber: '',
                      relationship: u.calmbandId ?? 'Connected Account',
                      isPrimary: _isPrimary,
                      canReceiveManualSos: _manualSos,
                      canReceiveAutomaticPanicAlerts: _autoPanic,
                      contactUserId: u.id,
                    ),
                  );
                },
          child: const Text('Add Emergency Contact'),
        ),
      ],
    );
  }
}
