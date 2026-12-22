import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

enum Activity {
  anything('Anything', '●'),
  coffee('Coffee', '☕'),
  food('Food', '🍜'),
  walk('A walk', '☀'),
  games('Games', '🎲');

  const Activity(this.label, this.symbol);
  final String label;
  final String symbol;
}

class Profile {
  const Profile(
    this.name,
    this.code, {
    this.deleting = false,
    this.guidelinesAccepted = true,
  });
  final String name;
  final String code;
  final bool deleting;
  final bool guidelinesAccepted;

  String get displayCode => code.length == 12
      ? '${code.substring(0, 4)}-${code.substring(4, 8)}-${code.substring(8)}'
      : code;
}

class Availability {
  const Availability(this.activity, this.expiresAt);
  final Activity activity;
  final DateTime expiresAt;

  bool activeAt(DateTime now) => expiresAt.isAfter(now);

  String remainingAt(DateTime now) {
    final minutes = (expiresAt.difference(now).inSeconds / 60).ceil();
    if (minutes < 1) return 'Ending now';
    if (minutes < 60) return '${minutes}m left';
    if (minutes % 60 == 0) return '${minutes ~/ 60}h left';
    return '${minutes ~/ 60}h ${minutes % 60}m left';
  }
}

enum FriendState { pending, accepted, blocked }

class FriendConnection {
  const FriendConnection({
    required this.id,
    required this.otherId,
    required this.name,
    required this.state,
    this.incoming = false,
    this.blockedByMe = false,
  });
  final String id;
  final String otherId;
  final String name;
  final FriendState state;
  final bool incoming;
  final bool blockedByMe;

  FriendConnection withState(FriendState state) => FriendConnection(
    id: id,
    otherId: otherId,
    name: name,
    state: state,
    incoming: incoming,
    blockedByMe: state == FriendState.blocked,
  );
}

abstract class WeTimeStore {
  String get uid;
  Stream<Profile?> profile();
  Stream<List<FriendConnection>> connections();
  Stream<Availability?> availability(String user);
  Future<void> mutate(String action, [Map<String, Object?> data = const {}]);
}

class FirebaseStore implements WeTimeStore {
  FirebaseStore(this.uid);
  @override
  final String uid;
  final _db = FirebaseFirestore.instance;

  @override
  Stream<Profile?> profile() {
    return _db.collection('profiles').doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return Profile(
        data['name'] as String? ?? '',
        data['code'] as String? ?? '',
        deleting: data['deleting'] == true,
        guidelinesAccepted: data['guidelinesAccepted'] == true,
      );
    });
  }

  @override
  Stream<List<FriendConnection>> connections() {
    return _db
        .collection('connections')
        .where('members', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final friends = snapshot.docs.map((doc) {
            final data = doc.data();
            final members = List<String>.from(data['members'] as List);
            final names = List<String>.from(data['names'] as List);
            final other = members.indexWhere((member) => member != uid);
            return FriendConnection(
              id: doc.id,
              otherId: members[other],
              name: names[other],
              state: FriendState.values.byName(data['state'] as String),
              incoming: data['sender'] != uid,
              blockedByMe: (data['blockedBy'] as List?)?.contains(uid) ?? false,
            );
          }).toList();
          return friends..sort((a, b) => a.name.compareTo(b.name));
        });
  }

  @override
  Stream<Availability?> availability(String user) {
    return _db.collection('availability').doc(user).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return Availability(
        Activity.values.byName(data['activity'] as String),
        (data['expiresAt'] as Timestamp).toDate(),
      );
    });
  }

  @override
  Future<void> mutate(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    await FirebaseFunctions.instance.httpsCallable('updateWeTime').call({
      ...data,
      'action': action,
    });
  }
}

class DemoStore implements WeTimeStore {
  DemoStore({DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    final now = this.clock();
    _statuses.addAll({
      'maya': Availability(
        Activity.coffee,
        now.add(const Duration(minutes: 45)),
      ),
      'jules': Availability(
        Activity.walk,
        now.add(const Duration(minutes: 90)),
      ),
    });
  }

  final DateTime Function() clock;
  final _changes = StreamController<void>.broadcast(sync: true);
  final _statuses = <String, Availability>{};
  final _friends = <FriendConnection>[
    for (final (id, name) in [('maya', 'Maya Chen'), ('jules', 'Jules Rivera')])
      FriendConnection(
        id: id,
        otherId: id,
        name: name,
        state: FriendState.accepted,
      ),
    const FriendConnection(
      id: 'sam',
      otherId: 'sam',
      name: 'Sam Okafor',
      state: FriendState.pending,
      incoming: true,
    ),
  ];
  Profile _profile = const Profile('Alex', '8E2A6CF91B73');

  @override
  String get uid => 'demo';

  Stream<T> _watch<T>(T Function() read) => Stream<T>.multi((controller) {
    final subscription = _changes.stream.listen((_) => controller.add(read()));
    controller.add(read());
    controller.onCancel = subscription.cancel;
  });

  @override
  Stream<Profile> profile() => _watch(() => _profile);

  @override
  Stream<List<FriendConnection>> connections() =>
      _watch(() => List.of(_friends));

  @override
  Stream<Availability?> availability(String user) =>
      _watch(() => _statuses[user]);

  @override
  Future<void> mutate(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    final id = data['id'];
    switch (action) {
      case 'setAvailability':
        final key = data['activity'] as String?;
        if (key == null) {
          _statuses.remove(uid);
        } else {
          _statuses[uid] = Availability(
            Activity.values.byName(key),
            clock().add(Duration(minutes: data['minutes'] as int)),
          );
        }
      case 'rotateInvite':
        _profile = Profile(
          _profile.name,
          _profile.code.split('').reversed.join(),
        );
      case 'requestFriend':
        throw StateError(
          'Invite codes connect real accounts when Firebase is enabled.',
        );
      case 'accept':
      case 'block':
        final index = _friends.indexWhere((friend) => friend.id == id);
        if (index >= 0) {
          _friends[index] = _friends[index].withState(
            action == 'accept' ? FriendState.accepted : FriendState.blocked,
          );
        }
      case 'remove':
        _friends.removeWhere((friend) => friend.id == id);
    }
    _changes.add(null);
  }

  void dispose() => _changes.close();
}
