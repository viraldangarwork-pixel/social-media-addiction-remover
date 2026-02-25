import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/schedule_entity.dart';

/// Create or edit a blocking schedule.
/// Validates time ranges and prevents overlapping schedules.
class ScheduleCreatePage extends StatefulWidget {
  final String? scheduleId; // null = create, non-null = edit

  const ScheduleCreatePage({super.key, this.scheduleId});

  @override
  State<ScheduleCreatePage> createState() => _ScheduleCreatePageState();
}

class _ScheduleCreatePageState extends State<ScheduleCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  TimeOfDayEntity _startTime = const TimeOfDayEntity(hour: 9, minute: 0);
  TimeOfDayEntity _endTime = const TimeOfDayEntity(hour: 18, minute: 0);
  Set<DayOfWeek> _activeDays = DayOfWeek.weekdays;
  bool _isLoading = false;
  String? _overlapError;

  bool get _isEditing => widget.scheduleId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      // In real app: load existing schedule from ScheduleBloc
      _nameController.text = 'Work Hours';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Schedule' : 'New Schedule'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Schedule name
            Text('Schedule Name', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: 'e.g., Work Hours, Evening Focus',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (val) =>
                  (val == null || val.trim().isEmpty) ? 'Name is required' : null,
            ),

            const SizedBox(height: 24),

            // Time range
            Text('Time Range', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimePickerButton(
                    label: 'Start',
                    time: _startTime,
                    onPick: (t) => setState(() {
                      _startTime = t;
                      _overlapError = null;
                    }),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward_rounded),
                ),
                Expanded(
                  child: _TimePickerButton(
                    label: 'End',
                    time: _endTime,
                    onPick: (t) => setState(() {
                      _endTime = t;
                      _overlapError = null;
                    }),
                  ),
                ),
              ],
            ),

            if (_overlapError != null) ...[
              const SizedBox(height: 8),
              Text(
                _overlapError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],

            const SizedBox(height: 24),

            // Day selector
            Text('Active Days', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            _DaySelector(
              selected: _activeDays,
              onChanged: (days) => setState(() => _activeDays = days),
            ),

            const SizedBox(height: 12),

            // Presets
            Row(
              children: [
                OutlinedButton(
                  onPressed: () => setState(() => _activeDays = DayOfWeek.weekdays),
                  child: const Text('Weekdays'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => setState(() => _activeDays = DayOfWeek.allDays),
                  child: const Text('Every Day'),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Save button
            FilledButton(
              onPressed: _isLoading ? null : _save,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Update Schedule' : 'Create Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_activeDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one day')),
      );
      return;
    }

    if (_startTime.toMinutes >= _endTime.toMinutes) {
      // Allow overnight (end < start) but flag same time
      if (_startTime.toMinutes == _endTime.toMinutes) {
        setState(() => _overlapError = 'Start and end times cannot be the same');
        return;
      }
    }

    setState(() => _isLoading = true);

    // In real app: dispatch ScheduleCreateBloc event
    // Overlap check happens in the use case layer
    final schedule = ScheduleEntity(
      id: widget.scheduleId ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      startTime: _startTime,
      endTime: _endTime,
      activeDays: _activeDays,
      blockedPackages: const [], // User will pick apps after
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await Future.delayed(const Duration(milliseconds: 500)); // Simulate save
    setState(() => _isLoading = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Schedule updated!' : 'Schedule created!',
          ),
        ),
      );
      context.pop();
    }
  }
}

class _TimePickerButton extends StatelessWidget {
  final String label;
  final TimeOfDayEntity time;
  final void Function(TimeOfDayEntity) onPick;

  const _TimePickerButton({
    required this.label,
    required this.time,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: time.hour, minute: time.minute),
        );
        if (picked != null) {
          onPick(TimeOfDayEntity(hour: picked.hour, minute: picked.minute));
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onBackground.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time.formatted,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  final Set<DayOfWeek> selected;
  final void Function(Set<DayOfWeek>) onChanged;

  const _DaySelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: DayOfWeek.values.map((day) {
        final isSelected = selected.contains(day);
        return GestureDetector(
          onTap: () {
            final newSet = Set<DayOfWeek>.from(selected);
            if (isSelected) {
              newSet.remove(day);
            } else {
              newSet.add(day);
            }
            onChanged(newSet);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline.withOpacity(0.1),
            ),
            child: Center(
              child: Text(
                day.shortName.substring(0, 1),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.onBackground.withOpacity(0.5),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
