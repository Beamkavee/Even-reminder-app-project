import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  @override
  Widget build(BuildContext context) => Drawer(
    child: ListView(
      children: [
        const DrawerHeader(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text('Event Reminder', style: TextStyle(fontSize: 24)),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: const Text('History'),
          onTap: () {
            Navigator.pop(context);
            Navigator.pushNamed(context, '/history');
          },
        ),
        const Divider(),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode),
          title: const Text('Theme'),
          value: isDark,
          onChanged: onThemeChanged,
        ),
      ],
    ),
  );
}
