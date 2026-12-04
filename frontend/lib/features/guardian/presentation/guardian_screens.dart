import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/network/api_error.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_gate.dart';
import '../data/guardian_api.dart';
import '../../../core/ui/kit.dart';
import '../../../domain/entities/verdict.dart';

/// Runs [action], refreshes the overview, and shows the API message on failure.
Future<bool> _act(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(GuardianApi api) action, {
  String? done,
}) async {
  try {
    await action(ref.read(guardianApiProvider));
    ref.invalidate(guardianOverviewProvider);
    if (done != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    }
    return true;
  } on ApiError catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    return false;
  }
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String body,
  String yes,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ==
    true;

/// Telepon / WhatsApp to the person being looked after (DESIGN §4.6).
class _ContactButtons extends StatelessWidget {
  const _ContactButtons({required this.phone, required this.name});

  final String? phone;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (phone == null) {
      return Text(
        '$name belum mengisi nomor kontak di akunnya.',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    final digits = phone!.replaceAll(RegExp(r'[^0-9]'), '');
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.call_rounded),
          label: const Text('Telepon'),
          onPressed: () => launchUrl(Uri.parse('tel:$phone')),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.chat_rounded),
          label: const Text('WhatsApp'),
          onPressed: () => launchUrl(
            Uri.parse('https://wa.me/$digits'),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }
}

/// S-50 Pendamping (PRD F-14).
class GuardianScreen extends ConsumerWidget {
  const GuardianScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final overview = ref.watch(guardianOverviewProvider);
    final t = Theme.of(context).textTheme;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pendamping')),
        body: ListView(
          padding: kPagePadding,
          children: [
            Text(
              'Hubungkan HP orang tua atau keluarga dengan HP Anda. Saat mereka menemukan sesuatu yang berbahaya, Anda langsung diberi tahu.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => ensureSignedIn(
                context,
                ref,
                reason: 'Mode Pendamping menghubungkan dua akun, jadi kedua pihak perlu masuk.',
              ),
              child: const Text('Masuk untuk memakai Mode Pendamping'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendamping'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(guardianOverviewProvider),
          ),
        ],
      ),
      body: switch (overview) {
        AsyncData(value: final o?) => RefreshIndicator(
          onRefresh: () => ref.refresh(guardianOverviewProvider.future),
          child: _Overview(o),
        ),
        AsyncError(:final error) => ListView(
          padding: kPagePadding,
          children: [
            Text(ApiError.from(error).message, style: t.bodyLarge),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => ref.invalidate(guardianOverviewProvider),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview(this.o);

  final GuardianOverview o;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final paused = o.pausedUntil;
    return ListView(
      padding: kPagePadding,
      children: [
        Text(
          'Keluarga yang Anda percaya diberi tahu saat Anda menemukan sesuatu yang berbahaya.',
          style: t.bodyMedium!.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        // S-53: approving is always the protected person's own decision.
        for (final p in o.pendingApprovals)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(p.name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${p.name} ingin menjadi pendamping Anda.',
                          style: t.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const SizedBox(height: 4),
                  Text(
                    'Bila disetujui, ${p.name} diberi tahu saat Anda menemukan sesuatu yang berisiko. ${p.name} tidak bisa melihat isi pesan, nomor, atau gambar Anda.',
                    style: t.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  // Stacked: the theme makes filled buttons full width, which
                  // a Row cannot lay out.
                  FilledButton(
                    onPressed: () => _act(
                      context,
                      ref,
                      (api) => api.approve(p.id),
                      done: '${p.name} sekarang pendamping Anda.',
                    ),
                    child: const Text('Setujui'),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: TextButton(
                      onPressed: () => _act(
                        context,
                        ref,
                        (api) => api.decline(p.id),
                        done: 'Permintaan ditolak.',
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (o.unreadAlerts > 0)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: context.risk.danger.container,
            child: ListTile(
              leading: Icon(
                context.risk.danger.icon,
                color: context.risk.danger.accent,
              ),
              title: Text('${o.unreadAlerts} peringatan baru'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/guardian/alerts'),
            ),
          ),
        const SectionTitle('Yang saya dampingi'),
        if (o.lookingAfter.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Belum ada.', style: t.bodyMedium),
          ),
        for (final l in o.lookingAfter)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(l.name),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l.name, style: t.titleMedium)),
                      if (l.status == 'active')
                        IconButton(
                          tooltip: 'Berhenti mendampingi',
                          icon: const Icon(Icons.link_off_rounded),
                          onPressed: () async {
                            if (await _confirm(
                                  context,
                                  'Berhenti mendampingi ${l.name}?',
                                  '${l.name} akan diberi tahu.',
                                  'Berhenti',
                                ) &&
                                context.mounted) {
                              await _act(
                                context,
                                ref,
                                (api) => api.revoke(l.id),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (l.status == 'active')
                    _ContactButtons(phone: l.phone, name: l.name)
                  else
                    Text(
                      'Menunggu persetujuan ${l.name}…',
                      style: t.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        MenuGroup([
          ListTile(
            leading: const IconTile(Icons.notifications_rounded),
            title: const Text('Lihat semua peringatan'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/guardian/alerts'),
          ),
        ]),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.dialpad_rounded),
          label: const Text('Dampingi seseorang'),
          onPressed: () => context.push('/guardian/join'),
        ),
        SectionTitle(
          'Pendamping saya (${o.myGuardians.length}/${o.maxGuardians})',
        ),
        if (o.myGuardians.isNotEmpty)
          MenuGroup([
            for (final g in o.myGuardians)
              ListTile(
                leading: InitialsAvatar(g.name),
                title: Text(g.name),
                trailing: IconButton(
                  tooltip: 'Hapus pendamping',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () async {
                    if (await _confirm(
                          context,
                          'Hapus ${g.name} sebagai pendamping?',
                          '${g.name} tidak akan diberi tahu lagi saat Anda menemukan sesuatu yang berisiko.',
                          'Hapus',
                        ) &&
                        context.mounted) {
                      await _act(context, ref, (api) => api.revoke(g.id));
                    }
                  },
                ),
              ),
          ]),
        if (o.myGuardians.length < o.maxGuardians) ...[
          if (o.myGuardians.isNotEmpty) const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah pendamping'),
            onPressed: () => context.push('/guardian/invite'),
          ),
        ],
        const SectionTitle('Kabari pendamping saat:'),
        RadioGroup<String>(
          groupValue: o.threshold,
          onChanged: (v) =>
              _act(context, ref, (api) => api.settings(threshold: v)),
          child: const MenuGroup([
            RadioListTile(value: 'danger', title: Text('Hanya BAHAYA')),
            RadioListTile(value: 'caution', title: Text('WASPADA juga')),
          ], indent: 16),
        ),
        const SizedBox(height: 16),
        if (paused != null) ...[
          Text('Dijeda sampai ${formatDateTime(paused)}.', style: t.bodyMedium),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () =>
                  _act(context, ref, (api) => api.settings(resume: true)),
              child: const Text('Lanjutkan sekarang'),
            ),
          ),
        ] else
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () => _act(
                context,
                ref,
                (api) => api.settings(
                  pausedUntil: DateTime.now().add(const Duration(hours: 24)),
                ),
                done: 'Pendamping tidak dikabari selama 24 jam.',
              ),
              child: const Text('Jeda 24 jam'),
            ),
          ),
        const SizedBox(height: kFieldGap),
        const PrivacyNote(
          'Pendamping hanya melihat jenis dan tingkat risiko, bukan isi pesan, nomor, atau gambar Anda.',
        ),
      ],
    );
  }
}

/// S-51 Kode undangan: shown once, valid 10 minutes.
class GuardianInviteScreen extends ConsumerStatefulWidget {
  const GuardianInviteScreen({super.key});

  @override
  ConsumerState<GuardianInviteScreen> createState() =>
      _GuardianInviteScreenState();
}

class _GuardianInviteScreenState extends ConsumerState<GuardianInviteScreen> {
  (int, String, DateTime)? _invite;
  String? _error;
  Timer? _tick;
  int _polls = 0;

  @override
  void initState() {
    super.initState();
    _create();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _error = null);
    try {
      final invite = await ref.read(guardianApiProvider).invite();
      if (mounted) setState(() => _invite = invite);
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  // Without push, the approval request is found by polling every 5 seconds.
  Future<void> _onTick() async {
    if (!mounted) return;
    setState(() {});
    if (_invite == null || ++_polls % 5 != 0) return;
    try {
      final o = await ref.refresh(guardianOverviewProvider.future);
      if (o != null && o.pendingApprovals.isNotEmpty && mounted) {
        context.pop();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final invite = _invite;
    final left = invite?.$3.difference(DateTime.now());
    final expired = left != null && left.isNegative;
    String two(int n) => n.toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah pendamping')),
      body: ListView(
        padding: kPagePadding,
        children: [
          Text(
            'Minta keluarga Anda membuka CekDulu → Pendamping → "Dampingi seseorang", lalu ketik kode ini:',
            style: t.bodyLarge,
          ),
          const SizedBox(height: 32),
          if (_error != null)
            Text(_error!, style: t.bodyLarge)
          else if (invite == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                child: Column(
                  children: [
                    Semantics(
                      label: 'Kode ${invite.$2.split('').join(' ')}',
                      child: ExcludeSemantics(
                        child: Text(
                          '${invite.$2.substring(0, 3)}  ${invite.$2.substring(3)}',
                          textAlign: TextAlign.center,
                          style: t.displayMedium?.copyWith(
                            fontSize: 40,
                            letterSpacing: 8,
                            fontWeight: FontWeight.w700,
                            color: expired
                                ? Theme.of(context).disabledColor
                                : null,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            expired
                                ? 'Kode sudah kedaluwarsa.'
                                : 'Berlaku ${left!.inMinutes}:${two(left.inSeconds % 60)} lagi',
                            textAlign: TextAlign.center,
                            style: t.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: kFieldGap),
            const PrivacyNote(
              'Pendamping hanya melihat jenis dan tingkat risiko, bukan isi pesan Anda.',
            ),
            const SizedBox(height: 24),
            if (expired)
              FilledButton(
                onPressed: _create,
                child: const Text('Buat kode baru'),
              )
            else ...[
              FilledButton.icon(
                icon: const Icon(Icons.share_rounded),
                label: const Text('Bagikan kode lewat WhatsApp'),
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Kode pendamping CekDulu saya: ${invite.$2}. Buka CekDulu → Pendamping → "Dampingi seseorang". Berlaku 10 menit.',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  await _act(
                    context,
                    ref,
                    (api) => api.cancelInvite(invite.$1),
                  );
                  if (context.mounted) context.pop();
                },
                child: const Text('Batalkan'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// S-52 Dampingi seseorang: type the 6-digit code.
class GuardianJoinScreen extends ConsumerStatefulWidget {
  const GuardianJoinScreen({super.key});

  @override
  ConsumerState<GuardianJoinScreen> createState() => _GuardianJoinScreenState();
}

class _GuardianJoinScreenState extends ConsumerState<GuardianJoinScreen> {
  final _code = TextEditingController();
  String? _error;
  GuardianLink? _waiting;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.length != 6) {
      setState(() => _error = 'Kode terdiri dari 6 angka.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await ref.read(guardianApiProvider).redeem(_code.text);
      ref.invalidate(guardianOverviewProvider);
      setState(() => _waiting = link);
    } on ApiError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final waiting = _waiting;
    return Scaffold(
      appBar: AppBar(title: const Text('Dampingi seseorang')),
      body: ListView(
        padding: kPagePadding,
        children: waiting != null
            ? [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox.square(
                          dimension: 28,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Menunggu persetujuan ${waiting.name}…',
                                style: t.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Minta ${waiting.name} membuka CekDulu → Pendamping, lalu ketuk Setujui.',
                                style: t.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.pop(),
                  child: const Text('Selesai'),
                ),
              ]
            : [
                Text(
                  'Ketik kode 6 angka yang ditunjukkan keluarga Anda di HP-nya.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  style: t.headlineMedium?.copyWith(letterSpacing: 8),
                  decoration: InputDecoration(
                    labelText: 'Kode',
                    errorText: _error,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: kFieldGap),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: const Text('Hubungkan'),
                ),
              ],
      ),
    );
  }
}

/// S-54 Peringatan: kind, level, modus and time only; opening marks them read.
class GuardianAlertsScreen extends ConsumerStatefulWidget {
  const GuardianAlertsScreen({super.key});

  @override
  ConsumerState<GuardianAlertsScreen> createState() =>
      _GuardianAlertsScreenState();
}

class _GuardianAlertsScreenState extends ConsumerState<GuardianAlertsScreen> {
  late Future<List<GuardianAlertItem>> _alerts = _load();

  Future<List<GuardianAlertItem>> _load() async {
    final api = ref.read(guardianApiProvider);
    final alerts = await api.alerts();
    final unread = alerts.where((a) => !a.read).toList();
    if (unread.isNotEmpty) {
      await Future.wait(unread.map((a) => api.markRead(a.id)));
      ref.invalidate(guardianOverviewProvider);
    }
    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Peringatan')),
      body: FutureBuilder(
        future: _alerts,
        builder: (context, snap) {
          if (snap.hasError) {
            return ListView(
              padding: kPagePadding,
              children: [
                Text(ApiError.from(snap.error!).message, style: t.bodyLarge),
                OutlinedButton(
                  onPressed: () => setState(() => _alerts = _load()),
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }
          final alerts = snap.data;
          if (alerts == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (alerts.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Belum ada peringatan.', style: t.bodyLarge),
            );
          }
          return ListView(
            padding: kPagePadding,
            children: [
              for (final a in alerts)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RiskIcon(
                              a.level == 'danger'
                                  ? RiskLevel.danger
                                  : RiskLevel.caution,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(a.message, style: t.titleMedium),
                            ),
                          ],
                        ),
                        if (a.modus.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Mirip modus: ${a.modus.join(', ')}',
                            style: t.bodyMedium,
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(formatDateTime(a.occurredAt), style: t.bodySmall),
                        const SizedBox(height: 12),
                        _ContactButtons(phone: a.phone, name: a.name),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
