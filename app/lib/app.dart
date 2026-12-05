import 'package:material_ui/material_ui.dart';

import 'core/app_state.dart';
import 'core/ui/theme.dart';
import 'features/explore/explore_page.dart';
import 'features/library/library_page.dart';
import 'features/map/map_page.dart';
import 'features/passport/passport_page.dart';

/// Nombre provisional: el definitivo está pendiente (D-06).
const appName = 'Rutas a pie';

class RutaApp extends StatelessWidget {
  const RutaApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
        home: const AppShell(),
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
    } else if (state.route == null) {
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
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explorar',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Mis rutas',
          ),
          NavigationDestination(
            icon: Icon(Icons.approval_outlined),
            selectedIcon: Icon(Icons.approval),
            label: 'Pasaporte',
          ),
        ],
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
            Text(
              'No se ha podido cargar la ruta.',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('$error', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
