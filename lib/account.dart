import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'board.dart';
import 'store.dart';
import 'theme.dart';

String accountError(Object error) {
  if (error is FirebaseFunctionsException) {
    if (error.code == 'unavailable') {
      return 'WeTime is temporarily unavailable. Try again shortly.';
    }
    if (error.code == 'internal') {
      return 'WeTime couldn’t complete that action. Please try again.';
    }
    return error.message ?? errorMessage(error);
  }
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' => 'Use at least six characters for your password.',
      'email-already-in-use' => 'This email already has an account.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Check your email and password, then try again.',
      'too-many-requests' => 'Too many attempts. Try again in a little while.',
      'network-request-failed' => 'Check your connection and try again.',
      _ => 'WeTime couldn’t complete sign-in. Please try again.',
    };
  }
  return errorMessage(error);
}

class AccountGate extends StatelessWidget {
  const AccountGate({this.deleteAccount = false, super.key});
  final bool deleteAccount;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const AccountFrame(
          title: 'Connection interrupted',
          child: Text('Restart WeTime and try again.'),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return AuthForm(deleteAccount: deleteAccount);
      if (deleteAccount) {
        return AccountSettings(
          key: ValueKey(user.uid),
          user: user,
          store: FirebaseStore(user.uid),
          deleting: false,
          standalone: true,
        );
      }
      return ProfileGate(key: ValueKey(user.uid), user: user);
    },
  );
}

class ProfileGate extends StatefulWidget {
  const ProfileGate({required this.user, super.key});
  final User user;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late final _store = FirebaseStore(widget.user.uid);
  late final _profile = _store.profile();

  void _account({bool deleting = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountSettings(
          user: widget.user,
          store: _store,
          deleting: deleting,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Profile?>(
    stream: _profile,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return AccountFrame(
          title: 'Profile unavailable',
          child: Column(
            children: [
              const Text('Check your connection and try again.'),
              TextButton(
                onPressed: FirebaseAuth.instance.signOut,
                child: const Text('Sign out'),
              ),
            ],
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.data?.deleting ?? false) {
        return AccountFrame(
          title: 'Finish deleting your account',
          child: FilledButton(
            onPressed: () => _account(deleting: true),
            child: const Text('Continue deletion'),
          ),
        );
      }
      if (snapshot.data == null) return SetUpProfile(store: _store);
      return BoardScreen(
        store: _store,
        openAccount: _account,
        describeError: accountError,
      );
    },
  );
}

class AuthForm extends StatefulWidget {
  const AuthForm({this.deleteAccount = false, super.key});
  final bool deleteAccount;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({bool reset = false}) async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty || (!reset && _password.text.isEmpty)) {
      setState(
        () => _message = reset
            ? 'Enter your email first.'
            : 'Enter your email and password.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final auth = FirebaseAuth.instance;
    try {
      if (reset) {
        await auth.sendPasswordResetEmail(email: email);
        if (mounted) {
          setState(
            () => _message =
                'If an account uses this email, a reset link is on its way.',
          );
        }
      } else if (_register) {
        await auth.createUserWithEmailAndPassword(
          email: email,
          password: _password.text,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: _password.text,
        );
      }
    } catch (error) {
      if (mounted) setState(() => _message = accountError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AccountFrame(
    title: widget.deleteAccount
        ? 'Delete your WeTime account'
        : _register
        ? 'Make time for friends.'
        : 'Make time for each other.',
    subtitle: widget.deleteAccount
        ? 'Sign in to verify ownership and remove your account and its data.'
        : _register
        ? null
        : 'See who’s free and share when you’re up for hanging out.',
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: [
              _register ? AutofillHints.newPassword : AutofillHints.password,
            ],
            decoration: const InputDecoration(labelText: 'Password'),
            onSubmitted: (_) => _submit(),
          ),
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(_message!, style: const TextStyle(color: muted)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_register ? 'Create account' : 'Sign in'),
          ),
          if (!widget.deleteAccount)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _register = !_register;
                      _message = null;
                    }),
              child: Text(
                _register ? 'I already have an account' : 'Create an account',
              ),
            ),
          if (!_register)
            TextButton(
              onPressed: _busy ? null : () => _submit(reset: true),
              child: const Text('Reset password'),
            ),
          TextButton(
            onPressed: () => _showPrivacy(context),
            child: const Text('Privacy policy'),
          ),
        ],
      ),
    ),
  );
}

class SetUpProfile extends StatefulWidget {
  const SetUpProfile({required this.store, super.key});
  final WeTimeStore store;

  @override
  State<SetUpProfile> createState() => _SetUpProfileState();
}

class _SetUpProfileState extends State<SetUpProfile> {
  final _name = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a display name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.mutate('saveProfile', {'name': _name.text.trim()});
    } catch (error) {
      if (mounted) setState(() => _error = accountError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AccountFrame(
    title: 'What should friends call you?',
    subtitle: 'This name appears on friend requests and in your circle.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          maxLength: 36,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Display name',
            errorText: _error,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Continue'),
        ),
        TextButton(
          onPressed: _busy ? null : FirebaseAuth.instance.signOut,
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
}

class AccountFrame extends StatelessWidget {
  const AccountFrame({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 415),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Brand(),
                const SizedBox(height: 31),
                Text(title, style: Theme.of(context).textTheme.headlineLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    subtitle!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                ],
                const SizedBox(height: 24),
                child,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class AccountSettings extends StatefulWidget {
  const AccountSettings({
    required this.user,
    required this.store,
    required this.deleting,
    this.standalone = false,
    super.key,
  });
  final User user;
  final WeTimeStore store;
  final bool deleting;
  final bool standalone;

  @override
  State<AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<AccountSettings> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteDialog(),
    );
    if (password == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final credential = EmailAuthProvider.credential(
        email: widget.user.email!,
        password: password,
      );
      await widget.user.reauthenticateWithCredential(credential);
      await widget.user.getIdToken(true);
      await widget.store.mutate('deleteAccount');
      await _signOut();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = accountError(error);
          _busy = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted && !widget.standalone) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.standalone ? 'Delete your WeTime account' : 'Account'),
      backgroundColor: canvas,
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 490),
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              widget.user.email ?? '',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _busy ? null : _signOut,
              child: const Text('Sign out'),
            ),
            TextButton(
              onPressed: () => _showPrivacy(context),
              child: const Text('Privacy policy'),
            ),
            const SizedBox(height: 13),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: _busy ? null : _delete,
              child: Text(
                widget.deleting ? 'Continue deletion' : 'Delete account',
              ),
            ),
            if (_error != null) ...[const SizedBox(height: 14), Text(_error!)],
            if (_busy) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    ),
  );
}

void _showPrivacy(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    const contact = String.fromEnvironment('WETIME_SUPPORT_EMAIL');
    return Scaffold(
      appBar: AppBar(
        title: const Text('WeTime privacy policy'),
        backgroundColor: canvas,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const Text(
                'WeTime uses Firebase to store your account email, display name, invite code, '
                'friend connections and current availability. Your email is used for sign-in '
                'and password recovery. It is not shown to friends.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Your display name is shared with people you send or receive a request from. '
                'Only accepted friends can see your current availability. WeTime does not ask '
                'for location or access to contacts.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Availability stops appearing after the time you choose or when you end it. '
                'You can remove or block friends from the Friends tab. Use Account → Delete account '
                'to remove your sign-in, profile, invites, friend connections and availability.',
              ),
              const SizedBox(height: 12),
              const Text(
                'A temporary account ID marker prevents old sign-in sessions from recreating '
                'a deleted profile. It is scheduled for automatic removal after two hours.',
              ),
              if (contact.isNotEmpty) ...[
                const SizedBox(height: 12),
                SelectableText('Privacy contact: $contact'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delete your WeTime account?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your profile, friends and availability will be deleted. Enter your password to confirm.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _password.text),
        child: const Text('Delete account'),
      ),
    ],
  );
}
