import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../core/widgets/settings_section.dart';
import '../../../../data/repositories/supabase_contact_invitation_repository.dart';

/// Displays pending Wearer-to-Contact account-linking invitations when
/// authenticated with Supabase.
class IncomingInvitationsSection extends ConsumerStatefulWidget {
  const IncomingInvitationsSection({super.key});

  @override
  ConsumerState<IncomingInvitationsSection> createState() =>
      _IncomingInvitationsSectionState();
}

class _IncomingInvitationsSectionState
    extends ConsumerState<IncomingInvitationsSection> {
  Future<List<ContactInvitation>>? _future;
  String? _busyId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() {
    final repo = ref.read(supabaseContactInvitationRepositoryProvider);
    if (repo != null) {
      _future = repo.fetchIncomingInvitations();
    } else {
      _future = null;
    }
  }

  Future<void> _respond(String id, bool accept) async {
    final repo = ref.read(supabaseContactInvitationRepositoryProvider);
    if (repo == null) return;

    setState(() => _busyId = id);
    try {
      await repo.respondToInvitation(invitationId: id, accept: accept);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Invitation accepted. Your account is now linked.'
                : 'Invitation declined.',
          ),
        ),
      );
      setState(_reload);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update invitation. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(supabaseContactInvitationRepositoryProvider);
    if (repo == null || _future == null) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<List<ContactInvitation>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SettingsSection(
            title: 'Wearer Invitations',
            children: [
              ListTile(
                leading: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                title: Text('Checking pending invitations...'),
              ),
            ],
          );
        }

        final invitations = snapshot.data ?? const <ContactInvitation>[];
        if (invitations.isEmpty) {
          return const SettingsSection(
            title: 'Wearer Invitations',
            children: [
              SettingsTile(
                icon: Icons.mark_email_read_outlined,
                title: 'No pending invitations',
                subtitle: 'Wearer account-linking requests will appear here',
              ),
            ],
          );
        }

        return SettingsSection(
          title: 'Wearer Invitations',
          children: invitations.map((inv) {
            final busy = _busyId == inv.id;
            return ListTile(
              leading: const Icon(Icons.person_add_alt_1_outlined),
              title: const Text('Emergency Contact Invitation'),
              subtitle: Text('Invited: ${inv.inviteeEmail}'),
              trailing: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _respond(inv.id, false),
                          child: const Text('Decline'),
                        ),
                        FilledButton(
                          onPressed: () => _respond(inv.id, true),
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
            );
          }).toList(),
        );
      },
    );
  }
}
