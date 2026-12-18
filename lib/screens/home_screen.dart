import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/reminder_event.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import '../widgets/add_event_sheet.dart';
import '../widgets/app_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late Future<List<ReminderEvent>> _events;
  late Timer _countdownTimer;
  late Timer _overdueTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _events = _loadEvents();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    _overdueTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        _reload();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer.cancel();
    _overdueTimer.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
    }
  }

  Future<List<ReminderEvent>> _loadEvents() async {
    await DatabaseHelper.instance.markOverdueEventsAsFailed(DateTime.now());
    return DatabaseHelper.instance.getPendingEventsSorted();
  }

  Future<void> _reload() async {
    final events = _loadEvents();
    if (mounted) {
      setState(() => _events = events);
    }
    await events;
  }

  Future<void> _addEvent() async {
    final event = await showModalBottomSheet<ReminderEvent>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddEventSheet(),
    );
    if (event == null || !mounted) {
      return;
    }

    await DatabaseHelper.instance.insertEvent(event);
    await NotificationService.instance.scheduleCountdownForEvent(event);
    if (mounted) {
      await _reload();
    }
  }

  Future<void> _complete(ReminderEvent event) async {
    await DatabaseHelper.instance.updateEventStatus(
      event.id,
      EventStatus.completed,
    );
    await NotificationService.instance.cancelCountdownForEvent(event.id);
    if (mounted) {
      await _reload();
    }
  }

  String _countdownText(ReminderEvent event) {
    final remaining = event.targetDateTime.difference(_now);
    if (remaining == Duration.zero) {
      return 'Due now';
    }
    if (remaining.isNegative) {
      final graceRemaining =
          const Duration(hours: 24) - _now.difference(event.targetDateTime);
      if (graceRemaining > Duration.zero) {
        return 'Overdue · ${_formatDuration(graceRemaining)} grace remaining';
      }
      return 'Past the grace period';
    }
    return '${_formatDuration(remaining)} remaining';
  }

  String _formatDuration(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    if (days > 0) {
      return '${days}d ${hours}h';
    }
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    }
    return 'Less than a minute';
  }

  void _showDetails(ReminderEvent event) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(event.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.description.isNotEmpty) Text(event.description),
            const SizedBox(height: 12),
            Text(
              'Deadline: ${DateFormat('MMM d, y • h:mm a').format(event.targetDateTime)}',
            ),
            const SizedBox(height: 6),
            Text(_countdownText(event)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      drawer: AppDrawer(
        isDark: widget.isDark,
        onThemeChanged: widget.onThemeChanged,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        onPressed: _addEvent,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<ReminderEvent>>(
          future: _events,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 180),
                  Center(
                    child: Text('Could not load events: ${snapshot.error}'),
                  ),
                ],
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final events = snapshot.data!;
            if (events.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 240),
                  Center(child: Text('No pending events. Tap + to add one.')),
                ],
              );
            }

            return ListView.builder(
              itemCount: events.length,
              itemBuilder: (context, index) {
                final event = events[index];
                final deadline = DateFormat('MMM d, y • h:mm a')
                    .format(event.targetDateTime);
                return Card(
                  child: ListTile(
                    onTap: () => _showDetails(event),
                    title: Text(event.title),
                    subtitle: Text('Due $deadline\n${_countdownText(event)}'),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                      tooltip: 'Mark completed',
                      onPressed: () => _complete(event),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
