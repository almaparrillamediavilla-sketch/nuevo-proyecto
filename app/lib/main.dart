import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/content/content_repository.dart';
import 'core/services/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final state = AppState(storage: PrefsStorage());
  await state.loadThemeMode();
  final content = ContentRepository();
  state.load(
    catalog: content.loadCatalog,
    route: content.loadRoute,
    recordings: content.loadRecordings,
    photos: content.loadPhotos,
    places: content.loadPlaces,
    albumArt: content.loadAlbumArt,
  );
  runApp(RutaApp(state: state));
}

/// Las tipografías van con la app bajo la licencia OFL, que pide incluirla.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Archivo', 'OFL-Archivo.txt'),
      ('Space Mono', 'OFL-SpaceMono.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
