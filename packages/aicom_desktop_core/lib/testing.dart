/// For the tests of the apps.
library;

import 'package:shared_preferences/shared_preferences.dart';

/// Starts an app in [language], with [preferences] saved from an earlier start.
void startIn(String language, {required String appId, Map<String, Object> preferences = const {}}) =>
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({...preferences, 'aicom_locale_code:$appId': language});
