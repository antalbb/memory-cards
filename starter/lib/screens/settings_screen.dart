import 'package:flutter/material.dart';
import '../utils/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // Read the saved reminder state and time from storage
  Future<void> _loadSettings() async {
    final service = NotificationService.instance;
    final enabled = await service.isReminderEnabled();
    final time = await service.getReminderTime();
    setState(() {
      _reminderEnabled = enabled;
      _reminderTime = TimeOfDay(hour: time.hour, minute: time.minute);
    });
  }

  // Turn the reminder on or off
  Future<void> _toggleReminder(bool enabled) async {
    final service = NotificationService.instance;
    if (enabled) {
      // Android 13+ asks the user to allow notifications
      final allowed = await service.requestPermission();
      if (!allowed) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please allow notifications for this app.')),
        );
        return; // keep the switch off
      }
      await service.scheduleReminder(_reminderTime.hour, _reminderTime.minute);
    } else {
      await service.cancelReminder();
    }
    if (!mounted) return;
    setState(() => _reminderEnabled = enabled);
  }

  // Let the user pick a new time and reschedule the reminder
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null) {
      await NotificationService.instance
          .scheduleReminder(picked.hour, picked.minute);
      if (!mounted) return;
      setState(() => _reminderTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Daily reminder'),
            subtitle: Text(
              _reminderEnabled
                  ? 'Reminder set for ${_reminderTime.format(context)}'
                  : 'Off',
            ),
            value: _reminderEnabled,
            onChanged: _toggleReminder,
          ),
          if (_reminderEnabled)
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Reminder time'),
              subtitle: Text(_reminderTime.format(context)),
              onTap: _pickTime,
            ),
        ],
      ),
    );
  }
}