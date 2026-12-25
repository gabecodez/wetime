import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'share_app.dart';
import 'store.dart';
import 'theme.dart';

String errorMessage(Object error) {
  if (error is StateError) return error.message.toString();
  return 'That didn’t go through. Please try again.';
}

class BoardScreen extends StatefulWidget {
  const BoardScreen({
    required this.store,
    this.demo = false,
    this.openAccount,
    this.describeError = errorMessage,
    this.clock,
    super.key,
  });
  final WeTimeStore store;
  final bool demo;
  final VoidCallback? openAccount;
  final String Function(Object) describeError;
  final DateTime Function()? clock;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late final _profile = widget.store.profile();
  late final _connections = widget.store.connections();
  late final _availability = widget.store.availability(widget.store.uid);
  DateTime get _now => widget.clock?.call() ?? DateTime.now();
  late final _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
    if (_tab == 0) setState(() {});
  });
  int _tab = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ticker;
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _mutate(
    String action,
    Map<String, Object?> data,
    String success,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.store.mutate(action, data);
      if (mounted) _message(success);
    } catch (error) {
      if (mounted) _message(widget.describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(Availability? current) async {
    final choice = await showModalBottomSheet<(Activity, int)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => AvailabilitySheet(initial: current?.activity),
    );
    if (choice != null && mounted) {
      await _mutate('setAvailability', {
        'activity': choice.$1.name,
        'minutes': choice.$2,
      }, 'Your friends can see you’re free.');
    }
  }

  Future<void> _enterCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const InviteDialog(),
    );
    if (code != null && mounted) {
      await _mutate('requestFriend', {'code': code}, 'Friend request sent.');
    }
  }

  Future<void> _rotate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace your invite code?'),
        content: const Text(
          'Anyone with your previous code will need the new one. Existing friends and requests stay in place.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace code'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _mutate('rotateInvite', {}, 'Invite code replaced.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Profile?>(
      stream: _profile,
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data;
        if (profile == null) {
          return Scaffold(
            body: Center(
              child: profileSnapshot.hasError
                  ? const Text('Your profile couldn’t load.')
                  : const CircularProgressIndicator(),
            ),
          );
        }
        return StreamBuilder<List<FriendConnection>>(
          stream: _connections,
          builder: (context, snapshot) {
            final friends = snapshot.data ?? const <FriendConnection>[];
            final incoming = friends
                .where(
                  (friend) =>
                      friend.state == FriendState.pending && friend.incoming,
                )
                .length;
            return Scaffold(
              body: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 18, 9),
                          child: Row(
                            children: [
                              const Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Brand(),
                                ),
                              ),
                              if (widget.demo)
                                const Padding(
                                  padding: EdgeInsets.only(right: 8),
                                  child: Text(
                                    'DEMO',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.3,
                                    ),
                                  ),
                                ),
                              const ShareAppButton(),
                              if (widget.openAccount != null)
                                IconButton(
                                  onPressed: widget.openAccount,
                                  tooltip: 'Account',
                                  icon: const Icon(
                                    Icons.manage_accounts_outlined,
                                    color: violet,
                                  ),
                                )
                              else
                                InitialAvatar(
                                  name: profile.name,
                                  color: coral,
                                  radius: 18,
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            key: PageStorageKey(_tab),
                            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                            children: _tab == 0
                                ? _today(context, profile, friends, snapshot)
                                : _friends(context, profile, friends, snapshot),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (index) => setState(() => _tab = index),
                backgroundColor: Colors.white,
                indicatorColor: lilac,
                elevation: 0,
                surfaceTintColor: Colors.transparent,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.bolt_outlined),
                    selectedIcon: Icon(Icons.bolt_rounded, color: violet),
                    label: 'Today',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: incoming > 0,
                      label: Text('$incoming'),
                      child: const Icon(Icons.people_outline_rounded),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: incoming > 0,
                      label: Text('$incoming'),
                      child: const Icon(Icons.people_rounded, color: violet),
                    ),
                    label: 'Friends',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _today(
    BuildContext context,
    Profile profile,
    List<FriendConnection> friends,
    AsyncSnapshot<List<FriendConnection>> connections,
  ) {
    final text = Theme.of(context).textTheme;
    final accepted = friends.where(
      (friend) => friend.state == FriendState.accepted,
    );
    final firstName = profile.name.split(RegExp(r'\s+')).first;
    return [
      Text('Hey, $firstName.', style: text.headlineLarge),
      const SizedBox(height: 7),
      Text(
        'A little free time goes a long way.',
        style: text.bodyLarge?.copyWith(color: muted),
      ),
      const SizedBox(height: 23),
      StreamBuilder<Availability?>(
        stream: _availability,
        builder: (context, snapshot) {
          final current = snapshot.data;
          final active = current?.activeAt(_now) ?? false;
          return AvailabilityCard(
            current: active ? current : null,
            now: _now,
            onShare: _busy ? null : () => _share(active ? current : null),
            onClear: _busy
                ? null
                : () => _mutate('setAvailability', {
                    'activity': null,
                  }, 'Availability ended.'),
            error: snapshot.hasError,
          );
        },
      ),
      const SizedBox(height: 25),
      Text('Your circle', style: text.titleLarge),
      const SizedBox(height: 3),
      Text(
        'See who’s free to hang out.',
        style: text.bodyMedium?.copyWith(color: muted),
      ),
      const SizedBox(height: 12),
      if (connections.hasError)
        const InfoCard(
          icon: Icons.wifi_off_rounded,
          text: 'Your friends couldn’t load. Check your connection.',
        )
      else if (connections.connectionState == ConnectionState.waiting)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: CircularProgressIndicator(),
          ),
        )
      else if (accepted.isEmpty)
        InfoCard(
          icon: Icons.people_outline_rounded,
          text: 'Add a friend to see when they’re free.',
          action: TextButton(
            onPressed: () => setState(() => _tab = 1),
            child: const Text('Find friends'),
          ),
        )
      else
        for (final friend in accepted)
          FriendAvailability(
            key: ValueKey(friend.id),
            store: widget.store,
            friend: friend,
            now: _now,
          ),
    ];
  }

  List<Widget> _friends(
    BuildContext context,
    Profile profile,
    List<FriendConnection> friends,
    AsyncSnapshot<List<FriendConnection>> snapshot,
  ) {
    final text = Theme.of(context).textTheme;
    final accepted = friends
        .where((friend) => friend.state == FriendState.accepted)
        .toList();
    final pending = friends
        .where((friend) => friend.state == FriendState.pending)
        .toList();
    final blocked = friends.where((friend) => friend.blockedByMe).toList();
    return [
      Text('Friends', style: text.headlineLarge),
      const SizedBox(height: 7),
      Text(
        'Make plans with people you know.',
        style: text.bodyLarge?.copyWith(color: muted),
      ),
      const SizedBox(height: 23),
      Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: lilac,
          borderRadius: BorderRadius.circular(23),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.key_rounded, color: violet, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Your invite code', style: text.titleMedium),
                ),
                IconButton(
                  onPressed: _busy ? null : _rotate,
                  tooltip: 'Replace invite code',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: violet,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      profile.displayCode,
                      style: text.titleLarge?.copyWith(letterSpacing: .8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: profile.displayCode),
                    );
                    if (mounted) _message('Invite code copied.');
                  },
                  tooltip: 'Copy invite code',
                  icon: const Icon(Icons.copy_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Send this code to someone you want to add.',
              style: TextStyle(color: muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        onPressed: _busy ? null : _enterCode,
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
        label: const Text('Enter a friend’s code'),
      ),
      if (snapshot.hasError) ...[
        const SizedBox(height: 18),
        const InfoCard(
          icon: Icons.wifi_off_rounded,
          text: 'Your friends couldn’t load. Check your connection.',
        ),
      ] else if (snapshot.connectionState == ConnectionState.waiting) ...[
        const SizedBox(height: 18),
        const Center(child: CircularProgressIndicator()),
      ] else ...[
        if (pending.isNotEmpty) ...[
          const SizedBox(height: 21),
          Text('Requests', style: text.titleLarge),
          const SizedBox(height: 8),
          for (final friend in pending) _connectionRow(friend),
        ],
        const SizedBox(height: 19),
        Text('Your circle', style: text.titleLarge),
        const SizedBox(height: 8),
        if (accepted.isEmpty)
          const InfoCard(
            icon: Icons.people_outline_rounded,
            text: 'Accepted friends will appear here.',
          ),
        for (final friend in accepted) _connectionRow(friend),
        if (blocked.isNotEmpty) ...[
          const SizedBox(height: 19),
          Text('Blocked', style: text.titleLarge),
          const SizedBox(height: 8),
          for (final friend in blocked) _connectionRow(friend),
        ],
      ],
    ];
  }

  Widget _connectionRow(FriendConnection friend) {
    final pending = friend.state == FriendState.pending;
    final blocked = friend.state == FriendState.blocked;
    return PersonCard(
      friend: friend,
      subtitle: blocked
          ? 'Blocked'
          : pending
          ? (friend.incoming ? 'Wants to connect' : 'Request sent')
          : 'Friend',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending && friend.incoming)
            IconButton.filledTonal(
              tooltip: 'Accept ${friend.name}',
              onPressed: _busy
                  ? null
                  : () => _mutate('accept', {
                      'id': friend.id,
                    }, 'Friend request accepted.'),
              icon: const Icon(Icons.check_rounded, size: 19),
            ),
          PopupMenuButton<String>(
            enabled: !_busy,
            tooltip: 'Options for ${friend.name}',
            onSelected: (action) async {
              if (action == 'report') {
                final reason = await showDialog<String>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: Text('Report ${friend.name}'),
                    children: [
                      for (final (value, label) in [
                        ('harassment', 'Harassment or threats'),
                        ('inappropriateName', 'Inappropriate display name'),
                        ('childSafety', 'Child safety'),
                        ('spam', 'Spam or impersonation'),
                        ('other', 'Other safety concern'),
                      ])
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(context, value),
                          child: Text(label),
                        ),
                    ],
                  ),
                );
                if (reason == null || !mounted) return;
                await _mutate('report', {
                  'id': friend.id,
                  'reason': reason,
                }, 'Report submitted.');
                return;
              }
              if (action == 'block') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Block ${friend.name}?'),
                    content: const Text(
                      'You’ll stop sharing availability, and this person can’t send a new request.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Block'),
                      ),
                    ],
                  ),
                );
                if (confirm != true || !mounted) return;
              }
              await _mutate(
                action,
                {'id': friend.id},
                action == 'block'
                    ? 'Person blocked.'
                    : blocked
                    ? 'Person unblocked.'
                    : pending
                    ? 'Request removed.'
                    : 'Friend removed.',
              );
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'remove',
                child: Text(
                  blocked
                      ? 'Unblock'
                      : pending
                      ? (friend.incoming ? 'Decline' : 'Cancel request')
                      : 'Remove friend',
                ),
              ),
              if (!blocked)
                const PopupMenuItem(value: 'block', child: Text('Block')),
              if (widget.store is FirebaseStore)
                const PopupMenuItem(value: 'report', child: Text('Report')),
            ],
          ),
        ],
      ),
    );
  }
}

class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    required this.current,
    required this.now,
    required this.onShare,
    required this.onClear,
    this.error = false,
    super.key,
  });
  final Availability? current;
  final DateTime now;
  final VoidCallback? onShare;
  final VoidCallback? onClear;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: violet)),
          const Positioned(top: 15, right: -15, child: _Orbit()),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: lime),
                    const SizedBox(width: 7),
                    Text(
                      current == null
                          ? 'YOUR AVAILABILITY'
                          : 'VISIBLE TO FRIENDS',
                      style: const TextStyle(
                        color: lime,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.55,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 42),
                  child: Text(
                    error
                        ? 'Status unavailable'
                        : current == null
                        ? 'Free to hang?'
                        : 'You’re free!',
                    style: text.headlineMedium?.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.only(right: 42),
                  child: Text(
                    error
                        ? 'Check your connection and try again.'
                        : current == null
                        ? 'Let friends know you’re up for something.'
                        : '${current!.activity.label}  ·  ${current!.remainingAt(now)}',
                    style: text.bodyMedium?.copyWith(
                      color: const Color(0xfff3edff),
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        icon: Icon(
                          current == null
                              ? Icons.bolt_rounded
                              : Icons.edit_outlined,
                          size: 19,
                        ),
                        onPressed: error ? null : onShare,
                        style: FilledButton.styleFrom(
                          backgroundColor: lime,
                          foregroundColor: ink,
                        ),
                        label: Text(
                          current == null ? 'I’m free' : 'Edit availability',
                        ),
                      ),
                    ),
                    if (current != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onClear,
                        tooltip: 'End availability',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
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
}

class _Orbit extends StatelessWidget {
  const _Orbit();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 118,
      height: 102,
      child: Stack(
        children: [
          Positioned(
            left: 16,
            top: 11,
            child: Transform.rotate(
              angle: -.52,
              child: Container(
                width: 105,
                height: 57,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(60),
                  border: Border.all(
                    color: const Color(0xff9a7af4),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const Positioned(top: 2, left: 33, child: WeTimeMark(size: 66)),
        ],
      ),
    ),
  );
}

class FriendAvailability extends StatefulWidget {
  const FriendAvailability({
    required this.store,
    required this.friend,
    required this.now,
    super.key,
  });
  final WeTimeStore store;
  final FriendConnection friend;
  final DateTime now;

  @override
  State<FriendAvailability> createState() => _FriendAvailabilityState();
}

class _FriendAvailabilityState extends State<FriendAvailability> {
  late final _status = widget.store.availability(widget.friend.otherId);

  @override
  Widget build(BuildContext context) => StreamBuilder<Availability?>(
    stream: _status,
    builder: (context, snapshot) {
      final status = snapshot.data;
      final active =
          !snapshot.hasError && (status?.activeAt(widget.now) ?? false);
      return PersonCard(
        friend: widget.friend,
        subtitle: active
            ? '${status!.activity.symbol}  ${status.activity.label}'
            : snapshot.hasError
            ? 'Availability unavailable'
            : snapshot.connectionState == ConnectionState.waiting
            ? 'Checking availability'
            : 'No active status',
        trailing: active
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xffe8f5ed),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  status!.remainingAt(widget.now),
                  style: const TextStyle(
                    color: green,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            : null,
      );
    },
  );
}

class PersonCard extends StatelessWidget {
  const PersonCard({
    required this.friend,
    required this.subtitle,
    this.trailing,
    super.key,
  });
  final FriendConnection friend;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    const colors = [
      coral,
      Color(0xffddf0c6),
      Color(0xffe4d9ff),
      Color(0xffffe5ac),
    ];
    final i =
        friend.name.codeUnits.fold(0, (sum, unit) => sum + unit) %
        colors.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          InitialAvatar(name: friend.name, color: colors[i]),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friend.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 5), trailing!],
        ],
      ),
    );
  }
}

class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    required this.name,
    required this.color,
    this.radius = 21,
    super.key,
  });
  final String name;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final pieces = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final initials = pieces
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundColor: ink,
        child: Text(
          initials,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    required this.icon,
    required this.text,
    this.action,
    super.key,
  });
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: line),
    ),
    child: Row(
      children: [
        Icon(icon, color: violet, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: muted)),
        ),
        ?action,
      ],
    ),
  );
}

class AvailabilitySheet extends StatefulWidget {
  const AvailabilitySheet({this.initial, super.key});
  final Activity? initial;

  @override
  State<AvailabilitySheet> createState() => _AvailabilitySheetState();
}

class _AvailabilitySheetState extends State<AvailabilitySheet> {
  late Activity _activity = widget.initial ?? Activity.anything;
  int _minutes = 60;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 35,
                  height: 4,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 17),
              Text(
                'What are you up for?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 5),
              const Text(
                'Only friends you’ve accepted can see this.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 4,
                children: [
                  for (final activity in Activity.values)
                    ChoiceChip(
                      label: Text('${activity.symbol}  ${activity.label}'),
                      selected: _activity == activity,
                      selectedColor: lilac,
                      onSelected: (_) => setState(() => _activity = activity),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'How long are you free?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 7,
                runSpacing: 4,
                children: [
                  for (final (minutes, label) in [
                    (30, '30 min'),
                    (60, '1 hour'),
                    (120, '2 hours'),
                    (240, '4 hours'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _minutes == minutes,
                      selectedColor: lilac,
                      onSelected: (_) => setState(() => _minutes = minutes),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(context, (_activity, _minutes)),
                  icon: const Icon(Icons.bolt_rounded, size: 19),
                  label: const Text('Share availability'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class InviteDialog extends StatefulWidget {
  const InviteDialog({super.key});

  @override
  State<InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<InviteDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _controller.text.toUpperCase().replaceAll(
      RegExp(r'[\s-]'),
      '',
    );
    if (!RegExp(r'^[0-9A-F]{12}$').hasMatch(code)) {
      setState(() => _error = 'Enter the 12-character invite code.');
      return;
    }
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a friend'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      autocorrect: false,
      textCapitalization: TextCapitalization.characters,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: 'Invite code',
        hintText: 'ABCD-1234-EF56',
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Send request')),
    ],
  );
}
