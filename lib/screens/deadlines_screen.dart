import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/application.dart';
import '../models/deadline_view.dart';
import '../providers/tracker_provider.dart';
import 'application_form_dialog.dart';

class DeadlinesScreen extends StatefulWidget {
  const DeadlinesScreen({super.key});

  @override
  State<DeadlinesScreen> createState() => _DeadlinesScreenState();
}

class _DeadlinesScreenState extends State<DeadlinesScreen> {
  final Map<String, TextEditingController> _newStepControllers = {};

  @override
  void dispose() {
    for (var c in _newStepControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _getController(String appId) {
    return _newStepControllers.putIfAbsent(
      appId,
      () => TextEditingController(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackerProvider>();
    final deadlines = provider.deadlines;

    // Three groups:
    // 1) "Still to apply" (not applied, deadline in the future or no deadline)
    // 2) "Deadline passed, not applied"
    // 3) "Already applied"

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final stillToApply = <DeadlineView>[];
    final deadlinePassedNotApplied = <DeadlineView>[];
    final alreadyApplied = <DeadlineView>[];

    for (var d in deadlines) {
      if (d.isApplied) {
        alreadyApplied.add(d);
      } else {
        if (d.deadline != null) {
          final dt = DateTime(
            d.deadline!.year,
            d.deadline!.month,
            d.deadline!.day,
          );
          if (dt.isBefore(today)) {
            deadlinePassedNotApplied.add(d);
          } else {
            stillToApply.add(d);
          }
        } else {
          stillToApply.add(d);
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deadlines & Action Steps',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F3864),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track pending deadlines, check off progress steps, and manage applications that need your attention.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              children: [
                _buildSectionGroup(
                  'Still to Apply (${stillToApply.length})',
                  stillToApply,
                  context,
                  Colors.orange,
                ),
                const SizedBox(height: 24),
                _buildSectionGroup(
                  'Deadline Passed, Not Applied (${deadlinePassedNotApplied.length})',
                  deadlinePassedNotApplied,
                  context,
                  Colors.red,
                ),
                const SizedBox(height: 24),
                _buildSectionGroup(
                  'Already Applied (${alreadyApplied.length})',
                  alreadyApplied,
                  context,
                  const Color(0xFF2A8C9E),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionGroup(
    String title,
    List<DeadlineView> items,
    BuildContext context,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 4, height: 20, color: accentColor),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F3864),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        items.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: const Text(
                  'No applications in this category.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                itemBuilder: (ctx, i) {
                  return _buildDeadlineCard(items[i], context);
                },
              ),
      ],
    );
  }

  Widget _buildDeadlineCard(DeadlineView item, BuildContext context) {
    final provider = context.read<TrackerProvider>();
    final steps = provider.getSteps(item.appId);
    final stepController = _getController(item.appId);

    final completedStepsCount = steps.where((s) => s.isDone).length;
    final totalStepsCount = steps.length;
    final progressRatio = totalStepsCount > 0
        ? completedStepsCount / totalStepsCount
        : 0.0;

    // Compute deadline chip text & color
    Widget deadlineChip = const SizedBox.shrink();
    if (item.deadline != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dt = DateTime(
        item.deadline!.year,
        item.deadline!.month,
        item.deadline!.day,
      );
      final diff = dt.difference(today).inDays;

      String text;
      Color color;
      if (diff < 0) {
        text =
            '${diff.abs()}d ago (${DateFormat('yyyy-MM-dd').format(item.deadline!)})';
        color = Colors.red;
      } else if (diff == 0) {
        text = 'DUE TODAY (${DateFormat('yyyy-MM-dd').format(item.deadline!)})';
        color = Colors.red;
      } else if (diff <= 7) {
        text =
            'In $diff days (${DateFormat('yyyy-MM-dd').format(item.deadline!)})';
        color = Colors.orange;
      } else {
        text =
            'In $diff days (${DateFormat('yyyy-MM-dd').format(item.deadline!)})';
        color = const Color(0xFF2A8C9E);
      }

      deadlineChip = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              diff <= 0 ? Icons.alarm_on : Icons.event,
              size: 14,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    } else {
      deadlineChip = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'No deadline set',
          style: TextStyle(
            color: Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }

    final appliedChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: item.isApplied
            ? Colors.green.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.isApplied
              ? Colors.green.withOpacity(0.4)
              : Colors.orange.withOpacity(0.4),
        ),
      ),
      child: Text(
        item.appliedState,
        style: TextStyle(
          color: item.isApplied ? Colors.green : Colors.orange,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );

    final appObj = provider.applications.firstWhere(
      (a) => a.appId == item.appId,
      orElse: () => Application(
        appId: item.appId,
        appType: item.appType,
        organization: item.organization,
        roleProgram: item.roleProgram,
        deadline: item.deadline,
        dateApplied: item.dateApplied,
        status: item.appliedState,
        createdAt: DateTime.now(),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Responsive Card Header using Wrap & ConstrainedBox to prevent horizontal overflow
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F3864).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.appType,
                          style: const TextStyle(
                            color: Color(0xFF1F3864),
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          item.organization,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F3864),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    deadlineChip,
                    appliedChip,
                    if (!item.isApplied)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2A8C9E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => provider.markAsApplied(item.appId),
                        icon: const Icon(Icons.check, size: 14),
                        label: const Text('Mark as Applied'),
                      ),
                    IconButton(
                      tooltip: 'Edit Application',
                      icon: const Icon(
                        Icons.edit,
                        size: 18,
                        color: Color(0xFF1F3864),
                      ),
                      onPressed: () async {
                        await showDialog(
                          context: context,
                          builder: (_) =>
                              ApplicationFormDialog(application: appObj),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),

            if (item.roleProgram != null && item.roleProgram!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.roleProgram!,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            if (appObj.applicationLink != null &&
                appObj.applicationLink!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () => provider.openLink(appObj.applicationLink!),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.link, size: 14, color: Color(0xFF2A8C9E)),
                    const SizedBox(width: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 450),
                      child: Text(
                        appObj.applicationLink!,
                        style: const TextStyle(
                          color: Color(0xFF2A8C9E),
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Checklist Progress Bar
            if (totalStepsCount > 0) ...[
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progressRatio,
                        minHeight: 6,
                        backgroundColor: Colors.grey.shade200,
                        color: progressRatio == 1.0
                            ? Colors.green
                            : const Color(0xFF2A8C9E),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${(progressRatio * 100).toInt()}% Done',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: progressRatio == 1.0
                          ? Colors.green
                          : const Color(0xFF1F3864),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            const Divider(height: 16),

            // Steps Checklist Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Checklist Steps ($completedStepsCount/$totalStepsCount completed)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
                if (steps.isEmpty)
                  TextButton.icon(
                    onPressed: () => provider.useStandardSteps(item.appId),
                    icon: const Icon(Icons.playlist_add, size: 16),
                    label: const Text(
                      'Use Standard Steps',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (steps.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'No checklist steps added yet. Click "Use Standard Steps" or add your custom steps below.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: steps.map((step) {
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 340,
                      minWidth: 260,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: step.isDone
                            ? Colors.green.withOpacity(0.04)
                            : Colors.grey.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: step.isDone,
                            activeColor: const Color(0xFF2A8C9E),
                            onChanged: (val) {
                              provider.updateStepDone(
                                item.appId,
                                step.stepId,
                                val ?? false,
                              );
                            },
                          ),
                          Expanded(
                            child: Text(
                              step.stepText,
                              style: TextStyle(
                                decoration: step.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: step.isDone
                                    ? Colors.grey
                                    : Colors.black87,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.grey,
                            ),
                            tooltip: 'Delete step',
                            onPressed: () =>
                                provider.deleteStep(item.appId, step.stepId),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 12),

            // Add Custom Step Input
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: TextField(
                      controller: stepController,
                      decoration: const InputDecoration(
                        hintText: 'Add custom checklist step (press Enter)...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (text) {
                        final trimmed = text.trim();
                        if (trimmed.isNotEmpty) {
                          provider.addStep(item.appId, trimmed);
                          stepController.clear();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1F3864),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () {
                    final text = stepController.text.trim();
                    if (text.isNotEmpty) {
                      provider.addStep(item.appId, text);
                      stepController.clear();
                    }
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Step', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
