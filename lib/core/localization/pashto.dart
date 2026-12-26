import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';

// Material and Widgets have full Pashto delegates. The Cupertino package
// also needs one for its editing controls in Material text fields.
class PashtoControls extends DefaultCupertinoLocalizations {
  const PashtoControls();
  @override
  String get backButtonLabel => 'شاته';
  @override
  String get cancelButtonLabel => 'لغوه کول';
  @override
  String get copyButtonLabel => 'کاپي کول';
  @override
  String get cutButtonLabel => 'پرې کول';
  @override
  String get pasteButtonLabel => 'نښلول';
  @override
  String get selectAllButtonLabel => 'ټول ټاکل';
  @override
  String get clearButtonLabel => 'پاکول';
  @override
  String get searchTextFieldPlaceholderLabel => 'لټون';
  @override
  String get alertDialogLabel => 'خبرتیا';
  @override
  String get shareButtonLabel => 'شریکول';
  @override
  String get lookUpButtonLabel => 'لټول';
  @override
  String get searchWebButtonLabel => 'په وېب کې لټون';
  @override
  String get modalBarrierDismissLabel => 'تړل';
  @override
  String get menuDismissLabel => 'مېنو تړل';
  @override
  String get noSpellCheckReplacementsLabel => 'بل ټکی ونه موندل شو';
  @override
  String get todayLabel => 'نن';
}

class PashtoControlsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const PashtoControlsDelegate();
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ps';
  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture<CupertinoLocalizations>(const PashtoControls());
  @override
  bool shouldReload(PashtoControlsDelegate old) => false;
}
