import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rw_core/rw_core.dart';

import 'app/app.dart';
import 'app/settings_cubit.dart';
import 'services/settings_store.dart';
import 'services/flutter_secret_store.dart';

Future<void> main() async {
  // Plugins such as secure storage talk to the platform, which needs the
  // binding before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicence();

  // One storage instance for the whole app, so every read and write uses the
  // same options. The PIN store will share it.
  const FlutterSecureStorage storage = FlutterSecureStorage();

  // Await the saved theme before the first frame: no light-to-dark flash.
  final SettingsCubit settings = await SettingsCubit.load(
    SecureSettingsStore(storage),
  );

  final pins = SecurePinRepository(FlutterSecretStore(storage));

  runApp(RwiziApp(settings: settings, pinRepository: pins));
}

/// Manrope is bundled under the SIL Open Font License, which asks for the
/// licence to travel with the font. This adds it to Flutter's licence page
/// (showLicensePage), next to the packages' licences.
void _registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    final String text = await rootBundle.loadString(
      'assets/fonts/manrope/OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(<String>['Manrope'], text);
  });
}
