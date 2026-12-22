import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../models/user.dart';
import '../services/services.dart';

enum SessionStatus { loading, guest, signedIn }

class SessionState {
  const SessionState({required this.status, this.user, this.workspace = Workspace.renter});

  const SessionState.loading() : this(status: SessionStatus.loading);

  final SessionStatus status;
  final User? user;

  /// Renting or owning. Owners can switch to renting from the menu.
  final Workspace workspace;

  bool get isSignedIn => status == SessionStatus.signedIn;
  bool get canOwn => user?.ownerEnabled ?? false;
}

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    _restore();
    return const SessionState.loading();
  }

  Future<void> _restore() async {
    final user = await ref.read(servicesProvider).auth.getCurrentUser();
    state = user == null ? const SessionState(status: SessionStatus.guest) : _signedIn(user);
  }

  /// Owners start in their dashboard, everyone else in search, as on the website.
  SessionState _signedIn(User user) => SessionState(
    status: SessionStatus.signedIn,
    user: user,
    workspace: user.ownerEnabled ? Workspace.owner : Workspace.renter,
  );

  Future<void> signIn(String email, String password) async {
    final user = await ref.read(servicesProvider).auth.signIn(email, password);
    state = _signedIn(user);
  }

  /// Creates the account and signs in. With [listProperty], also turns on the owner
  /// tools. Returns false if the account was made but the owner tools didn't turn on.
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    bool listProperty = false,
  }) async {
    final services = ref.read(servicesProvider);
    var user = await services.auth.register(fullName: fullName, email: email, password: password);
    var ownerOk = true;
    if (listProperty) {
      try {
        user = await services.users.enableOwner(user.id);
      } on Exception {
        ownerOk = false;
      }
    }
    if (ref.mounted) state = _signedIn(user);
    return ownerOk;
  }

  /// After the signed-in account changes elsewhere, e.g. its email was confirmed.
  /// Keeps the workspace the person is in.
  void userChanged(User user) {
    if (!state.isSignedIn || state.user!.id != user.id) return;
    state = SessionState(status: state.status, user: user, workspace: state.workspace);
  }

  Future<void> signInAsDemo(String userId) async {
    final user = await ref.read(servicesProvider).auth.signInAsDemo(userId);
    state = _signedIn(user);
  }

  Future<void> signOut() async {
    await ref.read(servicesProvider).auth.signOut();
    state = const SessionState(status: SessionStatus.guest);
  }

  void switchWorkspace(Workspace workspace) {
    if (!state.isSignedIn || (workspace == Workspace.owner && !state.canOwn)) return;
    state = SessionState(status: state.status, user: state.user, workspace: workspace);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);
