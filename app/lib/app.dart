import 'package:material_ui/material_ui.dart';

import 'core/app_state.dart';
import 'core/ui/pop.dart';
import 'core/ui/theme.dart';
import 'features/explore/explore_page.dart';
import 'features/library/library_page.dart';
import 'features/map/map_page.dart';
import 'features/passport/passport_page.dart';

/// Nombre provisional: el definitivo está pendiente (D-06).
const appName = 'Andamira';

class RutaApp extends StatelessWidget {
  const RutaApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ValueListenableBuilder(
        valueListenable: state.themeMode,
        builder: (context, mode, _) => MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: mode,
          home: const AppShell(),
        ),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final Widget body;
    if (state.loadError != null) {
      body = _LoadError(error: state.loadError!);
    } else if (!state.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = IndexedStack(
        index: _tab,
        children: [
          ExplorePage(onOpenTab: (i) => setState(() => _tab = i)),
          const MapPage(),
          const LibraryPage(),
          const PassportPage(),
        ],
      );
    }
    return AnnotatedRegion(
      value: statusBarFor(Theme.of(context).brightness),
      child: Scaffold(
        body: body,
        bottomNavigationBar: PopNavBar(
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
          items: const [
            (Icons.explore_outlined, 'Explorar'),
            (Icons.map_outlined, 'Mapa'),
            (Icons.bookmark_outline, 'Mis rutas'),
            (Icons.approval_outlined, 'Pasaporte'),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('No se ha podido cargar la ruta.', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('$error', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
