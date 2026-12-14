import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/application.dart';
import '../providers/tracker_provider.dart';
import 'application_form_dialog.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  String _searchQuery = '';
  String? _selectedTypeFilter;
  String? _selectedStatusFilter;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackerProvider>();
    final apps = provider.applications;

    // Calculate Summary metrics
    final total = apps.length;
    final applied = apps.where((a) => a.isApplied).length;
    final notAppliedYet = total - applied;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final dueIn7Days = apps.where((a) {
      if (a.deadline == null || a.isApplied) return false;
      final d = DateTime(a.deadline!.year, a.deadline!.month, a.deadline!.day);
      final diff = d.difference(today).inDays;
      return diff >= 0 && diff <= 7;
    }).length;

    final deadlinePassed = apps.where((a) {
      if (a.deadline == null || a.isApplied) return false;
      final d = DateTime(a.deadline!.year, a.deadline!.month, a.deadline!.day);
      return d.isBefore(today);
    }).length;

    final offers = apps
        .where(
          (a) =>
              a.status.toLowerCase() == 'offer' ||
              a.status.toLowerCase() == 'accepted',
        )
        .length;

    // Filter apps
    final filteredApps = apps.where((a) {
      if (_selectedTypeFilter != null &&
          _selectedTypeFilter != 'All' &&
          a.appType != _selectedTypeFilter) {
        return false;
      }
      if (_selectedStatusFilter != null &&
          _selectedStatusFilter != 'All' &&
          a.status != _selectedStatusFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchOrg = a.organization.toLowerCase().contains(q);
        final matchRole = a.roleProgram?.toLowerCase().contains(q) ?? false;
        final matchResume = a.resumeUsed?.toLowerCase().contains(q) ?? false;
        final matchOptions =
            a.optionsChosen?.toLowerCase().contains(q) ?? false;
        final matchNotes = a.notes?.toLowerCase().contains(q) ?? false;
        if (!matchOrg &&
            !matchRole &&
            !matchResume &&
            !matchOptions &&
            !matchNotes) {
          return false;
        }
      }
      return true;
    }).toList();

    // Sort by deadline (nulls last)
    filteredApps.sort((a, b) {
      if (a.deadline == null && b.deadline == null) return 0;
      if (a.deadline == null) return 1;
      if (b.deadline == null) return -1;
      return a.deadline!.compareTo(b.deadline!);
    });

    final df = DateFormat('yyyy-MM-dd');

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All Applications',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F3864),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Manage your job, internship, MS program, scholarship, and fellowship applications',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF2A8C9E),
                      side: const BorderSide(color: Color(0xFF2A8C9E)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () async {
                      final path = await provider.exportToExcel();
                      if (path != null && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Successfully exported to $path'),
                            backgroundColor: Colors.green,
                            action: SnackBarAction(
                              label: 'Open Folder',
                              textColor: Colors.white,
                              onPressed: () {
                                final folder = path.substring(
                                  0,
                                  path.lastIndexOf('\\'),
                                );
                                provider.openLink(
                                  Uri.directory(folder).toString(),
                                );
                              },
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.download),
                    label: const Text('Export Excel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F3864),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () async {
                      await showDialog(
                        context: context,
                        builder: (_) => const ApplicationFormDialog(),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Application'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Summary Cards - Responsive LayoutBuilder
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              // 6 cards total: choose columns based on available width
              int crossAxisCount = 6;
              if (width < 800) {
                crossAxisCount = 2;
              } else if (width < 1150) {
                crossAxisCount = 3;
              }

              final itemWidth =
                  (width - (crossAxisCount - 1) * 12) / crossAxisCount;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _buildSummaryCardItem(
                    'Total',
                    total.toString(),
                    Colors.blueGrey,
                    Icons.folder_open,
                    itemWidth,
                  ),
                  _buildSummaryCardItem(
                    'Applied',
                    applied.toString(),
                    const Color(0xFF2A8C9E),
                    Icons.check_circle_outline,
                    itemWidth,
                  ),
                  _buildSummaryCardItem(
                    'Not Applied Yet',
                    notAppliedYet.toString(),
                    Colors.orange,
                    Icons.hourglass_empty,
                    itemWidth,
                  ),
                  _buildSummaryCardItem(
                    'Due in 7 Days',
                    dueIn7Days.toString(),
                    Colors.deepOrange,
                    Icons.warning_amber,
                    itemWidth,
                  ),
                  _buildSummaryCardItem(
                    'Deadline Passed',
                    deadlinePassed.toString(),
                    Colors.red,
                    Icons.error_outline,
                    itemWidth,
                  ),
                  _buildSummaryCardItem(
                    'Offers / Accepted',
                    offers.toString(),
                    Colors.green,
                    Icons.celebration,
                    itemWidth,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Filters and Search
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 320,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search org, role, resume, notes...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 0,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  value: _selectedTypeFilter ?? 'All',
                  decoration: const InputDecoration(
                    labelText: 'Type Filter',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All', ...AppConstants.types]
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedTypeFilter = val),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  value: _selectedStatusFilter ?? 'All',
                  decoration: const InputDecoration(
                    labelText: 'Status Filter',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All', ...AppConstants.statuses]
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) =>
                      setState(() => _selectedStatusFilter = val),
                ),
              ),
              if (_searchQuery.isNotEmpty ||
                  (_selectedTypeFilter != null &&
                      _selectedTypeFilter != 'All') ||
                  (_selectedStatusFilter != null &&
                      _selectedStatusFilter != 'All'))
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _searchQuery = '';
                      _selectedTypeFilter = 'All';
                      _selectedStatusFilter = 'All';
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off, size: 16),
                  label: const Text('Reset Filters'),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Data Table / List
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: filteredApps.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No matching applications found.',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFF4F6F9),
                            ),
                            columns: const [
                              DataColumn(
                                label: Text(
                                  'Type',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Organization',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Role / Program',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Deadline',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Date Applied',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Status',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Resume Used',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Link',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Actions',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                            rows: filteredApps.map((app) {
                              final hasLink =
                                  app.applicationLink != null &&
                                  app.applicationLink!.trim().isNotEmpty;
                              return DataRow(
                                onSelectChanged: (_) async {
                                  await showDialog(
                                    context: context,
                                    builder: (_) =>
                                        ApplicationFormDialog(application: app),
                                  );
                                },
                                cells: [
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFF1F3864,
                                        ).withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        app.appType,
                                        style: const TextStyle(
                                          color: Color(0xFF1F3864),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      app.organization,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(app.roleProgram ?? '-')),
                                  DataCell(
                                    Text(
                                      app.deadline != null
                                          ? df.format(app.deadline!)
                                          : '-',
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      app.dateApplied != null
                                          ? df.format(app.dateApplied!)
                                          : '-',
                                    ),
                                  ),
                                  DataCell(_buildStatusChip(app.status)),
                                  DataCell(Text(app.resumeUsed ?? '-')),
                                  DataCell(
                                    hasLink
                                        ? InkWell(
                                            onTap: () => provider.openLink(
                                              app.applicationLink!,
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.open_in_new,
                                                  size: 16,
                                                  color: Color(0xFF2A8C9E),
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Open Link',
                                                  style: TextStyle(
                                                    color: Color(0xFF2A8C9E),
                                                    decoration: TextDecoration
                                                        .underline,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : const Text(
                                            '-',
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                  ),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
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
                                                  ApplicationFormDialog(
                                                    application: app,
                                                  ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: Colors.redAccent,
                                          ),
                                          onPressed: () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: const Text(
                                                  'Delete Application',
                                                ),
                                                content: Text(
                                                  'Delete application for "${app.organization}"?',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                          ctx,
                                                          false,
                                                        ),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  ElevatedButton(
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                          ctx,
                                                          true,
                                                        ),
                                                    child: const Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (confirm == true) {
                                              provider.deleteApplication(
                                                app.appId,
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCardItem(
    String title,
    String value,
    Color color,
    IconData icon,
    double width,
  ) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, color: color.withOpacity(0.7), size: 24),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'offer':
      case 'accepted':
        color = Colors.green;
        break;
      case 'applied':
      case 'under review':
      case 'interview / test':
        color = const Color(0xFF2A8C9E);
        break;
      case 'rejected':
      case 'withdrawn':
        color = Colors.red;
        break;
      case 'waitlisted':
        color = Colors.purple;
        break;
      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
