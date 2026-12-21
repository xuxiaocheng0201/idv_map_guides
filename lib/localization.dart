import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n;
import 'package:idv_map_guides/generated/l10n.dart';
import 'package:material_ui/material_ui.dart';

const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  S.delegate,
  // FIXME: https://github.com/getsentry/sentry-dart/issues/4048
  // ignore: deprecated_member_use
  flutter_l10n.GlobalMaterialLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
