import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/store.dart';
import '../services/importer.dart';
import '../services/reminders.dart' show navigatorKey;
import '../services/share_inbox.dart';
import '../services/sync_service.dart';
import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/upload.dart';
import 'screens/who_uses.dart';
import 'screens/delete_everything.dart';
import 'widgets/common.dart' show toast;
import 'widgets/motion.dart';

/// Decides what to show first: sign-in (until signed in), "restore or start new?" (after
/// Delete everything), setup, lock screen,
/// "who uses this phone?" (once per sign-in), or the app.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, this.relockAfter = const Duration(minutes: 1)});

  /// How long the app may stay in the background before it locks again.
  final Duration relockAfter;
  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> with WidgetsBindingObserver {
  DateTime? _pausedAt;

  bool _ready = false, _delivering = false;

  /// The lock screen shown over whatever was open when the app locked itself again.
  Route<void>? _lockRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShareInbox.instance.addListener(_deliverShare);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ShareInbox.instance.removeListener(_deliverShare);
    super.dispose();
  }

  /// Files shared to the app (Share → Family Health) open the upload flow, once the
  /// app is set up and unlocked: shared photos are the pages of one report; each
  /// PDF is a report of its own. The person is chosen there.
  Future<void> _deliverShare() async {
    if (!_ready || _delivering || !ShareInbox.instance.hasPending) return;
    _delivering = true;
    try {
      final shared = ShareInbox.instance.take();
      var failed = 0;
      // One file that can't be opened must not lose the others shared with it.
      Future<Uint8List?> readShared(SharedFile shared) async {
        try {
          if (!shared.isImage) return await shared.readPdf();
          final copy = File(shared.path);
          try {
            return await copy.readAsBytes();
          } finally {
            if (await copy.exists()) await copy.delete();
          }
        } catch (e) {
          debugPrint('Reading a shared file failed: $e');
          failed++;
          return null;
        }
      }
      final photos = [for (final f in shared) if (f.isImage) ?await readShared(f)];
      final files = <PickedFile>[
        if (photos.isNotEmpty) PickedFile('scan.pdf', await ImportService.pdfFromPhotos(photos), photos: photos),
        for (final f in shared)
          if (!f.isImage)
            if (await readShared(f) case final bytes?) PickedFile(f.name.toLowerCase().endsWith('.pdf') ? f.name : '${f.name}.pdf', bytes),
      ];
      if (failed > 0 && mounted) toast(context, failed == 1 ? 'Could not open a shared file' : 'Could not open $failed shared files', ok: false);
      if (files.isNotEmpty) await navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => UploadScreen(shared: files)));
    } catch (e) {
      debugPrint('Opening shared files failed: $e');
      if (mounted) toast(context, 'Could not open the shared files', ok: false);
    } finally {
      _delivering = false;
      if (ShareInbox.instance.hasPending) _deliverShare();
    }
  }

  /// Locks the app again. The lock screen goes on top of everything that is open
  /// (reports, sheets, dialogs), so nothing stays readable and nothing is lost:
  /// unlocking returns to the same place.
  void _relock(AppStore s) {
    if (_lockRoute != null) return;
    final nav = navigatorKey.currentState;
    final cover = _ready && s.unlocked && nav != null;
    s.unlocked = false;
    if (cover) {
      FocusManager.instance.primaryFocus?.unfocus();
      final route = PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: reduceMotion(context) ? Duration.zero : kPageMotion,
        pageBuilder: (_, _, _) => PopScope(canPop: false, child: LockScreen(onUnlocked: _closeLock)),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      );
      _lockRoute = route;
      nav.push(route);
    }
    s.changed();
  }

  void _closeLock() {
    final route = _lockRoute;
    _lockRoute = null;
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else {
      route.navigator?.removeRoute(route);
    }
  }

  /// Re-lock after the app has been in the background for a minute.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = context.read<AppStore>();
    if (state == AppLifecycleState.paused) {
      s.flushPendingSave();
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (s.prefs.lockEnabled && _pausedAt != null && DateTime.now().difference(_pausedAt!) > widget.relockAfter) _relock(s);
      _pausedAt = null;
      // Catching up with the web on resume is SyncService's job (it watches the lifecycle too).
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final sync = context.watch<SyncService?>();
    _ready = false; // shared files wait until the screens below are past
    // The lock was removed while it was showing (everything deleted from another device).
    if (_lockRoute != null && !s.prefs.lockEnabled) WidgetsBinding.instance.addPostFrameCallback((_) => _closeLock());
    // An account is required. Signing in first lets an existing family's records arrive before setup.
    if (sync != null && !sync.signedIn) return const LoginScreen();
    // After "Delete everything", the owner first chooses: restore the backup or start new.
    if (sync != null && sync.pendingBackup != null) return const RestoreChoiceScreen();
    if (!s.isSetUp && sync != null && sync.signedIn && sync.syncing) return const _Syncing();
    if (!s.isSetUp) return const OnboardingScreen();
    if (s.prefs.lockEnabled && !s.unlocked && _lockRoute == null) return const LockScreen();
    if (!s.prefs.deviceUserAsked && s.members.isNotEmpty) return const WhoUsesScreen();
    _ready = _lockRoute == null;
    if (_ready && ShareInbox.instance.hasPending) WidgetsBinding.instance.addPostFrameCallback((_) => _deliverShare());
    return const HomeShell();
  }
}

class _Syncing extends StatelessWidget {
  const _Syncing();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Getting your family’s records…', style: TextStyle(fontSize: 16))])),
      );
}
