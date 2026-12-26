import '../core/localization/pashto.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/planner.dart';
import '../core/models/calendar.dart';
import '../core/localization/strings.dart';
import '../core/storage/database.dart';
import '../features/dashboard/dashboard.dart';
import '../features/onboarding/setup.dart';
import '../features/onboarding/welcome_screen.dart';
import 'theme.dart';
import 'access.dart';
import '../core/storage/pin_vault.dart';
import 'appearance.dart';
import '../core/storage/backup_store.dart';
import '../features/backup/backup_screen.dart';
import '../features/backup/labels.dart';
import '../features/daily/reminders.dart';
import '../features/library/library.dart';
import '../features/records/records.dart';

final databaseProvider = Provider<AgahDatabase>((ref) {
  final db = AgahDatabase.local();
  ref.onDispose(db.close);
  return db;
});

final storeProvider = Provider<PlannerStore>(
  (ref) => ref.watch(databaseProvider),
);

final pinVaultProvider = Provider<PinVault>(
  (ref) => PinVault(ref.watch(databaseProvider)),
);

class AgahApp extends ConsumerStatefulWidget {
  const AgahApp({super.key});
  @override
  ConsumerState<AgahApp> createState() => _AgahAppState();
}

class _AgahAppState extends ConsumerState<AgahApp> with WidgetsBindingObserver {
  AccessMode? gate;
  bool cold = true;
  int epoch = 0;
  bool background = false;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async => gate != null;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (!background) {
        background = true;
        if (lockOnLeave || gate != null) _lock();
      }
    } else if (state == AppLifecycleState.resumed) {
      background = false;
    }
  }

  void _lock() {
    epoch++;
    FocusManager.instance.primaryFocus?.unfocus();
    if (plan?.profile != null) {
      setState(() {
        gate ??= AccessMode.unlock;
      });
    }
  }

  Future<void> _changePin(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (ctx) => AccessPage(
          vault: ref.read(pinVaultProvider),
          mode: AccessMode.change,
          onSuccess: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (result == true && mounted && context.mounted && gate == null) {
      messenger.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            context.t.say('PIN changed', 'کد ورود تغییر کرد.', 'کوډ بدل شو.'),
          ),
        ),
      );
    }
  }

  Widget _protected(BuildContext context, Widget child, PlannerStore store) {
    final mode = gate;
    final entryEpoch = epoch;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: mode != null,
          child: ExcludeFocus(
            excluding: mode != null,
            child: TickerMode(
              enabled: mode == null,
              child: ReminderHost(
                plan: mode != null || failed || setup || _inBackup
                    ? null
                    : plan,
                store: store,
                child: child,
              ),
            ),
          ),
        ),
        if (mode != null)
          HeroControllerScope.none(
            child: ScaffoldMessenger(
              child: Navigator(
                key: ValueKey((mode, entryEpoch)),
                onGenerateRoute: (_) => PageRouteBuilder<void>(
                  transitionDuration: Duration.zero,
                  reverseTransitionDuration: Duration.zero,
                  pageBuilder: (c, a, b) => AccessPage(
                    mode: mode,
                    vault: ref.read(pinVaultProvider),
                    onSuccess: () {
                      if (!mounted ||
                          gate != mode ||
                          epoch != entryEpoch ||
                          background) {
                        return;
                      }
                      setState(() {
                        cold = false;
                        gate = null;
                      });
                    },
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Planner? plan;
  Language language = Language.en;
  bool setup = false;
  bool failed = false;
  DaySystem? calendar;
  Future<void> setCalendar(DaySystem choice) async {
    final store = ref.read(storeProvider);
    try {
      if (store is AgahDatabase) await store.saveCalendar(choice.name);
      if (mounted) setState(() => calendar = choice);
    } catch (_) {
      if (mounted) {
        messenger.currentState?.showSnackBar(
          SnackBar(content: Text(Strings(language).fail)),
        );
      }
    }
  }

  bool twelve = true, lockOnLeave = false;
  Future<void> changeOption(String key, bool value) async {
    final store = ref.read(storeProvider);
    final old = key == 'twelve' ? twelve : lockOnLeave;
    void apply(bool v) {
      if (key == 'twelve') {
        twelve = v;
      } else {
        lockOnLeave = v;
      }
    }

    setState(() => apply(value));
    if (store is AgahDatabase) {
      try {
        await store.saveOption(key, value);
      } catch (_) {
        if (!mounted) return;
        if ((key == 'twelve' ? twelve : lockOnLeave) == value) {
          setState(() => apply(old));
        }
        messenger.currentState?.showSnackBar(
          SnackBar(content: Text(Strings(language).fail)),
        );
      }
    }
  }

  ThemeMode appearance = ThemeMode.system;
  bool _appearanceLoaded = false;
  late final light = agahTheme(Brightness.light);
  late final dark = agahTheme(Brightness.dark);

  Future<void> setMode(ThemeMode mode) async {
    if (mode == appearance) return;
    setState(() => appearance = mode);
    final store = ref.read(storeProvider);
    if (store is AgahDatabase) {
      try {
        await store.saveAppearance(mode.name);
      } catch (_) {
        if (mounted) {
          messenger.currentState?.showSnackBar(
            SnackBar(content: Text(Strings(language).fail)),
          );
        }
      }
    }
  }

  final messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load({int? createdAt}) async {
    try {
      final store = ref.read(storeProvider);
      final loaded = await store.read();
      if (!mounted) return;
      final protected =
          loaded.profile != null && await ref.read(pinVaultProvider).exists();
      if (!_appearanceLoaded && store is AgahDatabase) {
        try {
          final choice = await store.readAppearance();
          appearance =
              ThemeMode.values.where((e) => e.name == choice).firstOrNull ??
              ThemeMode.system;
        } catch (_) {
          // A missing device preference must not stop a profile from opening.
          appearance = ThemeMode.system;
        }
        try {
          final kind = await store.readCalendar();
          calendar = DaySystem.values.where((e) => e.name == kind).firstOrNull;
        } catch (_) {
          calendar = null;
        }
        try {
          final options = await store.readOptions();
          twelve = options['twelve'] ?? true;
          lockOnLeave = options['lockOnLeave'] ?? false;
        } catch (_) {
          lockOnLeave = true;
        }
        _appearanceLoaded = true;
      }
      if (!mounted) return;
      setState(() {
        if (loaded.profile == null) {
          cold = true;
          gate = null;
        } else if (!protected) {
          // An existing profile from a pre-PIN installation or a restored backup.
          cold = true;
          gate = AccessMode.enroll;
        } else if (createdAt != null && createdAt == epoch && !background) {
          cold = false;
          gate = null;
        } else if (cold ||
            (background && lockOnLeave) ||
            gate == AccessMode.enroll) {
          gate = AccessMode.unlock;
        }
        plan = loaded;
        language = loaded.profile?.language ?? Language.en;
        failed = false;
        setup = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
        });
      }
    }
  }

  Future<void> _save(Profile profile, String? pin) async {
    final store = ref.read(storeProvider);
    if (plan?.profile == null) {
      if (pin == null) throw StateError('PIN required');
      final start = epoch;
      await ref
          .read(pinVaultProvider)
          .enroll(pin, saveProfile: () => store.saveProfile(profile));
      if (mounted) await _load(createdAt: start);
    } else {
      if (gate != null) throw StateError('Profile locked');
      await store.saveProfile(profile);
      if (mounted) await _load();
    }
  }

  void _leave() {
    setState(() {
      language = plan?.profile?.language ?? Language.en;
      setup = false;
    });
  }

  bool _inBackup = false;
  int _revision = 0;

  Future<void> _backup(BuildContext context) async {
    if (_inBackup) return;
    setState(() => _inBackup = true);
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BackupScreen(
          store: BackupStore(ref.read(databaseProvider)),
          language: language,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      _revision++;
      await _load();
      if (!mounted) return;
      if (context.mounted && !failed) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(Strings(language).successRestore)),
          );
      }
    }
    setState(() => _inBackup = false);
  }

  Widget _body(BuildContext context) {
    if (failed) {
      return Scaffold(
        body: Panel(
          center: true,
          child: Column(
            children: [
              const Icon(Icons.storage_rounded, size: 48),
              const SizedBox(height: 14),
              Caption(context.t.loadingError, center: true),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () {
                  ref.invalidate(databaseProvider);
                  ref.invalidate(storeProvider);
                  setState(() {
                    failed = false;
                    plan = null;
                  });
                  _load();
                },
                child: Text(context.t.retry),
              ),
            ],
          ),
        ),
      );
    }
    final saved = plan;
    if (saved == null) {
      return const LaunchScreen();
    }
    if (cold && gate != null) return const SizedBox.shrink();
    if (setup) {
      return SetupScreen(
        previous: saved.profile,
        language: language,
        onLanguage: (l) => setState(() => language = l),
        onLeave: _leave,
        onSave: _save,
      );
    }
    if (saved.profile == null) {
      return WelcomeScreen(
        onLanguage: (l) => setState(() => language = l),
        restore: () => _backup(context),
        onStart: () => setState(() => setup = true),
      );
    }
    return Dashboard(
      key: ValueKey(_revision),
      lock: _lock,
      changePin: () => _changePin(context),
      backup: () => _backup(context),
      plan: saved,
      store: ref.read(storeProvider),
      reload: _load,
      edit: () => setState(() => setup = true),
      openRegister: (page, group) => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => RecordsScreen(
            store: ref.read(databaseProvider).records,
            plan: saved,
            page: page,
            group: group,
            refresh: _load,
          ),
        ),
      ),
      openLibrary: () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => LibraryScreen(
            store: ref.read(databaseProvider).library,
            plan: saved,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    return DeviceOptions(
      twelve: twelve,
      lockOnLeave: lockOnLeave,
      change: changeOption,
      child: Appearance(
        mode: appearance,
        setMode: setMode,
        child: CalendarScope(
          value: calendar ?? Strings(language).calendar,
          change: setCalendar,
          child: MaterialApp(
            scaffoldMessengerKey: messenger,
            themeMode: appearance,
            title: 'آگاه | Agah',
            debugShowCheckedModeBanner: false,
            theme: light,
            darkTheme: dark,
            locale: Locale(language.name),
            supportedLocales: const [Locale('fa'), Locale('ps'), Locale('en')],
            localizationsDelegates: const [
              PashtoControlsDelegate(),
              ...GlobalMaterialLocalizations.delegates,
            ],
            builder: (context, child) => _protected(context, child!, store),
            home: Builder(
              builder: (ctx) => Reveal(
                key: ValueKey(
                  failed
                      ? 'error'
                      : plan == null
                      ? 'splash'
                      : setup
                      ? 'setup'
                      : plan?.profile == null
                      ? 'welcome'
                      : 'home-$_revision',
                ),
                child: _body(ctx),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
