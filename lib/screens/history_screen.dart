import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/reminder_event.dart';
import '../services/database_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<ReminderEvent>> _events;

  @override
  void initState() {
    super.initState();
    _events = DatabaseHelper.instance.getHistoryEvents();
  }

  Future<void> _reload() async {
    final events = DatabaseHelper.instance.getHistoryEvents();
    setState(() => _events = events);
    await events;
  }

  Future<void> _markCompleted(ReminderEvent event) async {
    await DatabaseHelper.instance.updateEventStatus(
      event.id,
      EventStatus.completed,
    );
    if (mounted) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: FutureBuilder<List<ReminderEvent>>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load history: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final events = snapshot.data!;
          if (events.isEmpty) {
            return const Center(
              child: Text('No completed or failed events yet.'),
            );
          }

          return ListView.builder(
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              final failed = event.status == EventStatus.failed;
              return Card(
                child: ListTile(
                  leading: Icon(
                    failed ? Icons.cancel : Icons.check_circle,
                    color: failed ? Colors.red : Colors.green,
                  ),
                  title: Text(event.title),
                  subtitle: Text(
                    '${failed ? 'Failed' : 'Completed'} · ${DateFormat('MMM d, y').format(event.targetDateTime)}',
                  ),
                  trailing: failed
                      ? TextButton(
                          onPressed: () => _markCompleted(event),
                          child: const Text('Mark done'),
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
