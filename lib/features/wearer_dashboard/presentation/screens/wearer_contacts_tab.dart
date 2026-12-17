import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/status_color_utils.dart';
import '../../../../core/widgets/clinical_empty_state.dart';
import '../../../../core/widgets/responsive_content_container.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/emergency_contact.dart';
import '../widgets/connected_user_picker_dialog.dart';
import '../widgets/contact_form_dialog.dart';

/// Connected personal safety network for the Wearer workspace, highlighting
/// primary contact status, channel readiness, and per-contact alert preferences.
class WearerContactsTab extends ConsumerWidget {
  const WearerContactsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final contacts = ref.watch(emergencyContactsProvider);

    final autoCount = contacts
        .where((c) => c.canReceiveAutomaticPanicAlerts)
        .length;
    final sosCount = contacts.where((c) => c.canReceiveManualSos).length;
    final primaryContact = contacts.where((c) => c.isPrimary).firstOrNull;
    final hasAutoRecipient = autoCount > 0;
    final hasSosRecipient = sosCount > 0;

    return ResponsiveContentContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          _SafetyNetworkHub(
            totalContacts: contacts.length,
            primaryName: primaryContact?.name ?? 'None set',
            autoCount: autoCount,
            sosCount: sosCount,
            onAddContact: () =>
                _openContactDialog(context, ref, contacts.length),
          ),
          if (!hasAutoRecipient || !hasSosRecipient) ...[
            const SizedBox(height: AppSpacing.md),
            _NetworkWarningBanner(
              hasAutoRecipient: hasAutoRecipient,
              hasSosRecipient: hasSosRecipient,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (contacts.isEmpty)
            ClinicalEmptyState(
              icon: Icons.hub_outlined,
              title: 'No Emergency Contacts Added',
              message: 'Add at least one trusted contact to form your simulated safety network.',
              action: FilledButton.icon(
                onPressed: () => _openContactDialog(context, ref, 0),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Add First Contact'),
              ),
            )
          else
            ...List.generate(contacts.length, (index) {
              final contact = contacts[index];
              final isLast = index == contacts.length - 1;
              return _NetworkNodeRow(
                contact: contact,
                isLast: isLast,
                onEdit: () => _openContactDialog(
                  context,
                  ref,
                  contacts.length,
                  existing: contact,
                ),
                onDelete: () => ref
                    .read(emergencyContactsProvider.notifier)
                    .removeContact(contact.id),
                onMakePrimary: () => ref
                    .read(emergencyContactsProvider.notifier)
                    .setPrimaryContact(contact.id),
                onToggleAutomatic: (val) => ref
                    .read(emergencyContactsProvider.notifier)
                    .toggleAutomaticPanicPreference(contact.id, val),
                onToggleSos: (val) => ref
                    .read(emergencyContactsProvider.notifier)
                    .toggleManualSosPreference(contact.id, val),
              );
            }),
          const SizedBox(height: AppSpacing.sm),
          if (ref.watch(authenticatedUserIdProvider) != null)
            Center(
              child: TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.connections),
                icon: const Icon(Icons.people_outline, size: 18),
                label: const Text('Manage Connections & Requests'),
              ),
            ),
          Text(
            ref.watch(authenticatedUserIdProvider) != null
                ? 'Emergency alerts notify your linked Calm Band contacts via push & Notification Center.'
                : 'All notifications are simulated in-app only during this prototype phase.',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openContactDialog(
    BuildContext context,
    WidgetRef ref,
    int currentCount, {
    EmergencyContact? existing,
  }) async {
    final isAuthenticated = ref.read(authenticatedUserIdProvider) != null;
    final result = await showDialog<EmergencyContact>(
      context: context,
      builder: (_) => (existing == null && isAuthenticated)
          ? const ConnectedUserPickerDialog()
          : ContactFormDialog(
              existingContact: existing,
              nextPriorityOrder: currentCount + 1,
            ),
    );
    if (result == null) return;

    final notifier = ref.read(emergencyContactsProvider.notifier);
    if (existing == null) {
      notifier.addContact(result);
    } else {
      notifier.updateContact(result);
    }
  }
}

class _SafetyNetworkHub extends StatelessWidget {
  const _SafetyNetworkHub({
    required this.totalContacts,
    required this.primaryName,
    required this.autoCount,
    required this.sosCount,
    required this.onAddContact,
  });

  final int totalContacts;
  final String primaryName;
  final int autoCount;
  final int sosCount;
  final VoidCallback onAddContact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [accent.withValues(alpha: 0.16), const Color(0xFF0F181D)]
              : [accent.withValues(alpha: 0.10), Colors.white],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.28 : 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.16),
                ),
                child: Icon(Icons.hub_outlined, color: accent, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Safety Network',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$totalContacts connected contact(s) • Primary: $primaryName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                onPressed: onAddContact,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _NetworkStat(
                  label: 'Auto-Alert Ready',
                  count: autoCount,
                  accent: accent,
                ),
              ),
              Container(
                width: 1,
                height: 24,
                color: theme.colorScheme.outlineVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: _NetworkStat(
                    label: 'Manual SOS Ready',
                    count: sosCount,
                    accent: accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NetworkStat extends StatelessWidget {
  const _NetworkStat({
    required this.label,
    required this.count,
    required this.accent,
  });

  final String label;
  final int count;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = count > 0
        ? accent
        : StatusColorUtils.critical(theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: AppTypography.numeric(
            (theme.textTheme.titleMedium ?? const TextStyle(fontSize: 18))
                .copyWith(fontWeight: FontWeight.w700, color: color),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _NetworkWarningBanner extends StatelessWidget {
  const _NetworkWarningBanner({
    required this.hasAutoRecipient,
    required this.hasSosRecipient,
  });

  final bool hasAutoRecipient;
  final bool hasSosRecipient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final critical = StatusColorUtils.critical(theme.brightness);

    final message = !hasAutoRecipient && !hasSosRecipient
        ? 'Warning: No contacts are currently enabled for automatic panic alerts or manual SOS.'
        : !hasAutoRecipient
        ? 'Note: No contact is enabled for Automatic Panic Alerts.'
        : 'Note: No contact is enabled for Manual SOS.';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: critical.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: critical.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: critical, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: critical,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkNodeRow extends StatelessWidget {
  const _NetworkNodeRow({
    required this.contact,
    required this.isLast,
    required this.onEdit,
    required this.onDelete,
    required this.onMakePrimary,
    required this.onToggleAutomatic,
    required this.onToggleSos,
  });

  final EmergencyContact contact;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMakePrimary;
  final ValueChanged<bool> onToggleAutomatic;
  final ValueChanged<bool> onToggleSos;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = contact.isPrimary
        ? (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488))
        : theme.colorScheme.outline;

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 11.25,
            top: AppSpacing.lg + 16,
            bottom: 0,
            child: Container(
              width: 1.5,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
        Positioned(
          left: 6,
          top: AppSpacing.lg,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: contact.isPrimary ? accent : Colors.transparent,
              border: Border.all(color: accent, width: 2),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: 24 + AppSpacing.sm,
            bottom: AppSpacing.md,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: contact.isPrimary
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                accent.withValues(alpha: 0.14),
                                const Color(0xFF111A20),
                              ]
                            : [accent.withValues(alpha: 0.08), Colors.white],
                      )
                    : null,
                color: contact.isPrimary
                    ? null
                    : (isDark
                          ? const Color(0xFF111A20)
                          : theme.colorScheme.surfaceContainerLow),
                border: Border.all(
                  color: contact.isPrimary
                      ? accent.withValues(alpha: 0.40)
                      : theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.55,
                        ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.14),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _initials(contact.name),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: contact.isPrimary
                                  ? accent
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  contact.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                                if (contact.isPrimary)
                                  StatusBadge(
                                    label: 'Primary',
                                    color: accent,
                                    icon: Icons.star_outline_rounded,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${contact.relationship} • ${contact.phoneNumber}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'primary') onMakePrimary();
                          if (action == 'edit') onEdit();
                          if (action == 'delete') onDelete();
                        },
                        itemBuilder: (context) => [
                          if (!contact.isPrimary)
                            const PopupMenuItem(
                              value: 'primary',
                              child: Text('Set as Primary'),
                            ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit Contact'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Remove Contact'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Automatic Panic Alerts'),
                    subtitle: const Text(
                      'Notified when simulated panic detection triggers',
                    ),
                    value: contact.canReceiveAutomaticPanicAlerts,
                    onChanged: onToggleAutomatic,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Manual SOS Alerts'),
                    subtitle: const Text(
                      'Notified when you press and hold Manual SOS',
                    ),
                    value: contact.canReceiveManualSos,
                    onChanged: onToggleSos,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
