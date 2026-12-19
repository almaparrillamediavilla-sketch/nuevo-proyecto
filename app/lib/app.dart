import 'package:material_ui/material_ui.dart';

import 'core/app_state.dart';
import 'core/ui/motion.dart';
import 'core/ui/pop.dart';
import 'core/ui/theme.dart';
import 'features/explore/explore_page.dart';
import 'features/library/library_page.dart';
import 'features/passport/passport_page.dart';
import 'features/places/places_page.dart';
import 'features/welcome/welcome_page.dart';

/// Nombre provisional: el definitivo está pendiente (D-06).
const appName = 'Andamira';

/// La misma que en pubspec.yaml, sin el número de compilación.
const appVersion = '0.19.5';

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
    // La primera vez, la intro; al terminarla, la app aparece con un
    // fundido.
    final welcome = state.loadError == null && state.loaded && state.welcomeSeen == false;
    return AnimatedSwitcher(
      duration: Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(a), child: child),
      ),
      child: welcome
          ? WelcomePage(key: const ValueKey('welcome'), onDone: state.markWelcomeSeen)
          : KeyedSubtree(key: const ValueKey('app'), child: _app(context, state)),
    );
  }

  Widget _app(BuildContext context, AppState state) {
    final Widget body;
    if (state.loadError != null) {
      body = _LoadError(error: state.loadError!);
    } else if (!state.loaded || state.welcomeSeen == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = IndexedStack(
        index: _tab,
        children: [
          ExplorePage(onOpenTab: (i) => setState(() => _tab = i)),
          const PlacesPage(),
          LibraryPage(onOpenTab: (i) => setState(() => _tab = i)),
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
          items: [
            const PopNavItem(Icons.explore_outlined, Icons.explore, 'Explorar'),
            const PopNavItem(Icons.place_outlined, Icons.place, 'Lugares'),
            const PopNavItem(Icons.bookmark_outline, Icons.bookmark, 'Mis rutas'),
            PopNavItem(
              Icons.approval_outlined,
              Icons.approval,
              'Pasaporte',
              dot: state.loaded && state.albumNews,
            ),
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
