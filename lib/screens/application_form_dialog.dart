import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/application.dart';
import '../providers/tracker_provider.dart';

class ApplicationFormDialog extends StatefulWidget {
  final Application? application;

  const ApplicationFormDialog({super.key, this.application});

  @override
  State<ApplicationFormDialog> createState() => _ApplicationFormDialogState();
}

class _ApplicationFormDialogState extends State<ApplicationFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late String _appType;
  late String _status;
  late TextEditingController _orgController;
  late TextEditingController _roleController;
  late TextEditingController _resumeController;
  late TextEditingController _docsController;
  late TextEditingController _optionsController;
  late TextEditingController _linkController;
  late TextEditingController _contactController;
  late TextEditingController _notesController;

  DateTime? _deadline;
  DateTime? _dateApplied;
  DateTime? _followUpDate;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final app = widget.application;
    _appType = app?.appType ?? AppConstants.types.first;
    _status = app?.status ?? AppConstants.statuses.first;

    _orgController = TextEditingController(text: app?.organization ?? '');
    _roleController = TextEditingController(text: app?.roleProgram ?? '');
    _resumeController = TextEditingController(text: app?.resumeUsed ?? '');
    _docsController = TextEditingController(text: app?.otherDocs ?? '');
    _optionsController = TextEditingController(text: app?.optionsChosen ?? '');
    _linkController = TextEditingController(text: app?.applicationLink ?? '');
    _contactController = TextEditingController(text: app?.contact ?? '');
    _notesController = TextEditingController(text: app?.notes ?? '');

    _deadline = app?.deadline;
    _dateApplied = app?.dateApplied;
    _followUpDate = app?.followUpDate;
  }

  @override
  void dispose() {
    _orgController.dispose();
    _roleController.dispose();
    _resumeController.dispose();
    _docsController.dispose();
    _optionsController.dispose();
    _linkController.dispose();
    _contactController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(
    BuildContext context,
    DateTime? initial,
    Function(DateTime) onSelected,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<TrackerProvider>();

    var finalStatus = _status;
    if (_dateApplied != null && finalStatus == 'Planned') {
      finalStatus = 'Applied';
    }

    final isNew = widget.application == null;
    final appId = widget.application?.appId ?? Application.generateId();

    final app = Application(
      appId: appId,
      appType: _appType,
      organization: _orgController.text.trim(),
      roleProgram: _roleController.text.trim().isEmpty
          ? null
          : _roleController.text.trim(),
      deadline: _deadline,
      dateApplied: _dateApplied,
      status: finalStatus,
      resumeUsed: _resumeController.text.trim().isEmpty
          ? null
          : _resumeController.text.trim(),
      otherDocs: _docsController.text.trim().isEmpty
          ? null
          : _docsController.text.trim(),
      optionsChosen: _optionsController.text.trim().isEmpty
          ? null
          : _optionsController.text.trim(),
      applicationLink: _linkController.text.trim().isEmpty
          ? null
          : _linkController.text.trim(),
      contact: _contactController.text.trim().isEmpty
          ? null
          : _contactController.text.trim(),
      followUpDate: _followUpDate,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: widget.application?.createdAt ?? DateTime.now(),
    );

    try {
      await provider.saveApplication(app, isNew: isNew);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Application'),
        content: Text(
          'Are you sure you want to delete the application for "${widget.application?.organization}"? This will also remove all its steps.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && widget.application != null) {
      setState(() => _isSaving = true);
      try {
        await context.read<TrackerProvider>().deleteApplication(
          widget.application!.appId,
        );
        if (mounted) Navigator.of(context).pop(true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('yyyy-MM-dd');
    final isEditing = widget.application != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 700,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Edit Application' : 'Add New Application',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F3864),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _appType,
                              decoration: const InputDecoration(
                                labelText: 'Application Type *',
                                border: OutlineInputBorder(),
                              ),
                              items: AppConstants.types
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(t),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _appType = val ?? _appType),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _status,
                              decoration: const InputDecoration(
                                labelText: 'Status *',
                                border: OutlineInputBorder(),
                              ),
                              items: AppConstants.statuses
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) =>
                                  setState(() => _status = val ?? _status),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _orgController,
                        decoration: const InputDecoration(
                          labelText: 'Organization / University *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Organization is required'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _roleController,
                        decoration: const InputDecoration(
                          labelText: 'Role / Program / Scholarship Title',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Deadline',
                                border: OutlineInputBorder(),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _deadline == null
                                          ? 'No deadline'
                                          : df.format(_deadline!),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_deadline != null)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              setState(() => _deadline = null),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.calendar_today,
                                          size: 18,
                                        ),
                                        onPressed: () => _selectDate(
                                          context,
                                          _deadline,
                                          (d) => setState(() => _deadline = d),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Date Applied',
                                border: OutlineInputBorder(),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _dateApplied == null
                                          ? 'Not applied yet'
                                          : df.format(_dateApplied!),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_dateApplied != null)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 18,
                                          ),
                                          onPressed: () => setState(
                                            () => _dateApplied = null,
                                          ),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.calendar_today,
                                          size: 18,
                                        ),
                                        onPressed: () => _selectDate(
                                          context,
                                          _dateApplied,
                                          (d) =>
                                              setState(() => _dateApplied = d),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _resumeController,
                              decoration: const InputDecoration(
                                labelText: 'Resume Version Used',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _docsController,
                              decoration: const InputDecoration(
                                labelText: 'Other Docs Submitted',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _optionsController,
                              decoration: const InputDecoration(
                                labelText:
                                    'Options Chosen (track, location, intake)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _contactController,
                              decoration: const InputDecoration(
                                labelText: 'Contact / Referral',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _linkController,
                              decoration: const InputDecoration(
                                labelText: 'Application Link (URL)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Follow-up Date',
                                border: OutlineInputBorder(),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _followUpDate == null
                                          ? 'None'
                                          : df.format(_followUpDate!),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_followUpDate != null)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 18,
                                          ),
                                          onPressed: () => setState(
                                            () => _followUpDate = null,
                                          ),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.calendar_today,
                                          size: 18,
                                        ),
                                        onPressed: () => _selectDate(
                                          context,
                                          _followUpDate,
                                          (d) =>
                                              setState(() => _followUpDate = d),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Outcome / Notes / Interview feedback',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  isEditing
                      ? TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                          onPressed: _isSaving ? null : _delete,
                          icon: const Icon(Icons.delete),
                          label: const Text('Delete'),
                        )
                      : const SizedBox.shrink(),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1F3864),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        onPressed: _isSaving ? null : _save,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isEditing ? 'Save Changes' : 'Add Application',
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
