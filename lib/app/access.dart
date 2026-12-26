import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/localization/strings.dart';
import '../core/storage/pin_vault.dart';
import 'theme.dart';

extension AccessWords on Strings {
  String get pinLabel =>
      say('4-digit PIN', 'کد ورود چهاررقمی', 'څلور رقمي کوډ');
  String get repeatPin => say('Confirm PIN', 'تکرار کد ورود', 'کوډ بیا ولیکئ');
  String get newPin =>
      say('New 4-digit PIN', 'کد چهاررقمی جدید', 'نوی څلور رقمي کوډ');
  String get choosePin =>
      say('Create a PIN', 'تعیین کد ورود', 'د ننوتلو کوډ وټاکئ');
  String get changePin => say('Change PIN', 'تغییر کد ورود', 'کوډ بدلول');
  String get lockNow => say('Lock now', 'قفل کردن آگاه', 'آګاه قلف کړئ');
  String get pinHint => say(
    'Remember this PIN. It is for this device only. Keep a separate encrypted backup.',
    'کد را به خاطر بسپار. این کد فقط برای ورود در همین دستگاه است. پشتیبان رمزدار جداگانه بساز.',
    'کوډ په یاد وساتئ. دا یوازې د همدې وسیلې لپاره دی. جلا رمز شوی شاتړ جوړ کړئ.',
  );
  String get invalidPin => say(
    'Enter exactly four digits.',
    'چهار رقم وارد کن.',
    'څلور رقمونه ولیکئ.',
  );
  String get mismatch =>
      say('PINs do not match.', 'دو کد یکسان نیستند.', 'کوډونه یو شان نه دي.');
  String get incorrect => say(
    'Incorrect PIN. Try again.',
    'کد درست نیست. دوباره وارد کن.',
    'کوډ ناسم دی. بیا هڅه وکړئ.',
  );
  String waitPin(int s) => say(
    'Try again in $s seconds.',
    'پس از ${number(s)} ثانیه دوباره امتحان کن.',
    'له ${number(s)} ثانیو وروسته بیا هڅه وکړئ.',
  );
  String get unlock => say('Unlock', 'ورود به آگاه', 'آګاه ته ننوتل');
}

class PinField extends StatelessWidget {
  const PinField({
    super.key,
    required this.controller,
    required this.label,
    this.match,
    this.next = false,
    this.enabled = true,
    this.submit,
  });
  final TextEditingController controller;
  final String label;
  final TextEditingController? match;
  final bool next, enabled;
  final VoidCallback? submit;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: true,
      obscuringCharacter: '•',
      keyboardType: TextInputType.number,
      textInputAction: next ? TextInputAction.next : TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      enableInteractiveSelection: false,
      autofillHints: null,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      style: const TextStyle(letterSpacing: 9, fontSize: 20),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[0-9۰-۹٠-٩]')),
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        errorMaxLines: 2,
      ),
      validator: (v) {
        if (!validPin(v ?? '')) return t.invalidPin;
        if (match != null && asciiPin(match!.text) != asciiPin(v!)) {
          return t.mismatch;
        }
        return null;
      },
      onFieldSubmitted: submit == null ? null : (_) => submit!(),
    );
  }
}

enum AccessMode { enroll, unlock, change }

class AccessPage extends StatefulWidget {
  const AccessPage({
    super.key,
    required this.vault,
    required this.mode,
    required this.onSuccess,
  });
  final PinVault vault;
  final AccessMode mode;
  final VoidCallback onSuccess;
  @override
  State<AccessPage> createState() => _AccessPageState();
}

class _AccessPageState extends State<AccessPage> with WidgetsBindingObserver {
  final form = GlobalKey<FormState>();
  final current = TextEditingController(),
      fresh = TextEditingController(),
      repeat = TextEditingController();
  bool busy = false, help = false;
  String? error;
  int wait = 0;
  Timer? timer;
  bool get changing => widget.mode == AccessMode.change;
  bool get creating => widget.mode == AccessMode.enroll;
  bool get enabled => !busy && wait == 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!creating) unawaited(refreshWait());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      current.clear();
      fresh.clear();
      repeat.clear();
    } else if (state == AppLifecycleState.resumed && !creating) {
      unawaited(refreshWait());
    }
  }

  Future<void> refreshWait() async {
    try {
      final seconds = await widget.vault.remaining();
      if (!mounted) return;
      timer?.cancel();
      setState(() => wait = seconds);
      if (seconds > 0) {
        timer = Timer.periodic(const Duration(seconds: 1), (tick) {
          if (wait <= 1) tick.cancel();
          if (mounted) setState(() => wait = wait > 0 ? wait - 1 : 0);
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = context.t.loadingError);
    }
  }

  Future<void> confirm() async {
    if (!enabled || !form.currentState!.validate()) return;
    final t = context.t;
    setState(() {
      busy = true;
      error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      if (creating) {
        await widget.vault.enroll(fresh.text);
      } else {
        if (changing && asciiPin(fresh.text) == asciiPin(current.text)) {
          setState(
            () => error = t.say(
              'Choose a different PIN.',
              'کد جدید باید متفاوت باشد.',
              'نوی کوډ باید جلا وي.',
            ),
          );
          return;
        }
        final ok = await widget.vault.verify(
          current.text,
          replaceWith: changing ? fresh.text : null,
        );
        if (!mounted) return;
        if (!ok) {
          current.clear();
          await refreshWait();
          if (mounted) setState(() => error = wait > 0 ? null : t.incorrect);
          return;
        }
      }
      if (mounted) widget.onSuccess();
    } catch (_) {
      if (mounted) setState(() => error = t.fail);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    current.dispose();
    fresh.dispose();
    repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = Theme.of(context).colorScheme;
    final headline = creating
        ? t.choosePin
        : changing
        ? t.changePin
        : t.say('Welcome back', 'خوش آمدی', 'ښه راغلاست');
    return PopScope(
      canPop: changing && !busy,
      child: Scaffold(
        appBar: changing
            ? AppBar(
                leading: BackButton(
                  onPressed: busy ? null : () => Navigator.maybePop(context),
                ),
              )
            : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 405),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Wordmark(size: 43, paired: true)),
                    const SizedBox(height: 26),
                    Surface(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: CircleAvatar(
                                radius: 26,
                                backgroundColor: c.secondaryContainer,
                                child: Icon(
                                  changing
                                      ? Icons.key_rounded
                                      : Icons.lock_outline_rounded,
                                  color: c.onSecondaryContainer,
                                  size: 25,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              headline,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Caption(
                              creating
                                  ? t.pinHint
                                  : changing
                                  ? t.say(
                                      'Verify the current PIN first.',
                                      'اول کد فعلی را وارد کن.',
                                      'لومړی اوسنی کوډ ولیکئ.',
                                    )
                                  : t.say(
                                      'Enter your PIN to open Agah.',
                                      'برای ورود، کد چهاررقمی‌ات را وارد کن.',
                                      'د ننوتلو لپاره خپل څلور رقمي کوډ ولیکئ.',
                                    ),
                              center: true,
                            ),
                            const SizedBox(height: 20),
                            if (!creating)
                              PinField(
                                key: const Key('entry-code'),
                                controller: current,
                                enabled: enabled,
                                label: changing
                                    ? t.say(
                                        'Current PIN',
                                        'کد فعلی',
                                        'اوسنی کوډ',
                                      )
                                    : t.pinLabel,
                                next: changing,
                                submit: changing ? null : confirm,
                              ),
                            if (creating || changing) ...[
                              if (changing) const SizedBox(height: 14),
                              PinField(
                                key: const Key('set-code'),
                                controller: fresh,
                                label: t.newPin,
                                next: true,
                                enabled: enabled,
                              ),
                              const SizedBox(height: 14),
                              PinField(
                                key: const Key('repeat-code'),
                                controller: repeat,
                                match: fresh,
                                label: t.repeatPin,
                                enabled: enabled,
                                submit: confirm,
                              ),
                            ],
                            if (error != null || wait > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    wait > 0 ? t.waitPin(wait) : error!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: c.error),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 20),
                            FilledButton(
                              key: const Key('pin-submit'),
                              onPressed: enabled ? confirm : null,
                              child: busy
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      creating || changing ? t.save : t.unlock,
                                    ),
                            ),
                            if (!creating && !changing) ...[
                              const SizedBox(height: 4),
                              TextButton(
                                onPressed: () => setState(() => help = !help),
                                child: Text(
                                  t.say(
                                    'Forgot your PIN?',
                                    'کد را فراموش کردی؟',
                                    'کوډ مو هېر شوی؟',
                                  ),
                                ),
                              ),
                              if (help)
                                Caption(
                                  t.say(
                                    'There is no master PIN. If you have a .agah backup and its password, restore it on another device. Do not delete the original data.',
                                    'کد عمومی وجود ندارد. اگر پشتیبان .agah و رمز آن را داری، در دستگاه دیگری بازیابی کن. معلومات این دستگاه را حذف نکن.',
                                    'عمومي کوډ نشته. که د .agah شاتړ او پټنوم لرئ، په بله وسیله یې بېرته واخلئ. د دې وسیلې معلومات مه ړنګوئ.',
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
