import 'package:flutter/material.dart';
import 'core.dart';
import 'home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.i.load();
  runApp(const Mindforge());
}

class Mindforge extends StatelessWidget {
  const Mindforge({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        title: 'Mindforge',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          colorSchemeSeed: Pal.accent,
          scaffoldBackgroundColor: Pal.bg,
          cardColor: Pal.card,
        ),
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _Shell();
}

class _Shell extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext c) => AnimatedBuilder(
        animation: Store.i,
        builder: (_, __) => Scaffold(
          body: SafeArea(child: [TodayPage(), TrainPage(), ProgressPage()][tab]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), selectedIcon: Icon(Icons.wb_sunny), label: 'Today'),
              NavigationDestination(icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'Train'),
              NavigationDestination(icon: Icon(Icons.radar_outlined), selectedIcon: Icon(Icons.radar), label: 'Progress'),
            ],
          ),
        ),
      );
}
