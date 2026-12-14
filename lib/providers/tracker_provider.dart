import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as excel_lib;
import 'package:url_launcher/url_launcher.dart';
import '../db/database_service.dart';
import '../models/application.dart';
import '../models/application_step.dart';
import '../models/deadline_view.dart';
import '../models/app_settings.dart';

class TrackerProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();

  List<Application> _applications = [];
  List<DeadlineView> _deadlines = [];
  final Map<String, List<ApplicationStep>> _stepsCache = {};

  bool _isLoading = false;
  String? _errorMessage;
  bool _connectionFailed = false;
  AppSettings _settings = AppSettings();

  List<Application> get applications => _applications;
  List<DeadlineView> get deadlines => _deadlines;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get connectionFailed => _connectionFailed;
  AppSettings get settings => _settings;

  List<ApplicationStep> getSteps(String appId) => _stepsCache[appId] ?? [];

  Future<void> init() async {
    _isLoading = true;
    _errorMessage = null;
    _connectionFailed = false;
    notifyListeners();

    try {
      _settings = await _db.getSettings();
      // Test connection first
      bool connected = await _db.testConnection();
      if (!connected) {
        _connectionFailed = true;
        _errorMessage =
            'Could not connect to SQL Server database "${_settings.database}" on server "${_settings.server}". Please check your connection settings.';
      } else {
        await refreshData();
      }
    } catch (e) {
      _connectionFailed = true;
      _errorMessage = 'Database connection error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _applications = await _db.fetchApplications();
      _deadlines = await _db.fetchDeadlines();
      _stepsCache.clear();
      for (var app in _applications) {
        _stepsCache[app.appId] = await _db.fetchSteps(app.appId);
      }
      _connectionFailed = false;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> testAndSaveSettings(AppSettings newSettings) async {
    _settings = newSettings;
    await _db.saveSettings(newSettings);
    bool connected = await _db.testConnection();
    if (connected) {
      _connectionFailed = false;
      await refreshData();
      return true;
    } else {
      _connectionFailed = true;
      _errorMessage =
          'Connection test failed. Please verify server and authentication details.';
      notifyListeners();
      return false;
    }
  }

  Future<void> saveApplication(Application app, {bool isNew = false}) async {
    try {
      List<String>? initialSteps;
      if (isNew) {
        initialSteps = AppConstants.defaultStepsList;
      }
      await _db.saveApplication(app, initialSteps: initialSteps);
      await refreshData();
    } catch (e) {
      _errorMessage = 'Failed to save application: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteApplication(String appId) async {
    try {
      await _db.deleteApplication(appId);
      await refreshData();
    } catch (e) {
      _errorMessage = 'Failed to delete application: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateStepDone(String appId, int stepId, bool isDone) async {
    try {
      await _db.updateStepDone(stepId, isDone);
      // Update local cache
      if (_stepsCache.containsKey(appId)) {
        _stepsCache[appId] = _stepsCache[appId]!.map((s) {
          if (s.stepId == stepId) {
            return s.copyWith(isDone: isDone);
          }
          return s;
        }).toList();
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Failed to update step: $e';
      notifyListeners();
    }
  }

  Future<void> addStep(String appId, String stepText) async {
    try {
      await _db.addStep(appId, stepText);
      _stepsCache[appId] = await _db.fetchSteps(appId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to add step: $e';
      notifyListeners();
    }
  }

  Future<void> deleteStep(String appId, int stepId) async {
    try {
      await _db.deleteStep(stepId);
      _stepsCache[appId] = await _db.fetchSteps(appId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete step: $e';
      notifyListeners();
    }
  }

  Future<void> useStandardSteps(String appId) async {
    try {
      // Add any missing standard steps
      final existingSteps = _stepsCache[appId] ?? [];
      final existingTexts = existingSteps
          .map((s) => s.stepText.toLowerCase())
          .toSet();
      for (var std in AppConstants.defaultStepsList) {
        if (!existingTexts.contains(std.toLowerCase())) {
          await _db.addStep(appId, std);
        }
      }
      _stepsCache[appId] = await _db.fetchSteps(appId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to add standard steps: $e';
      notifyListeners();
    }
  }

  Future<void> markAsApplied(String appId) async {
    try {
      final app = _applications.firstWhere((a) => a.appId == appId);
      final updated = app.copyWith(
        status: 'Applied',
        dateApplied: app.dateApplied ?? DateTime.now(),
      );
      await _db.saveApplication(updated);
      await refreshData();
    } catch (e) {
      _errorMessage = 'Failed to mark as applied: $e';
      notifyListeners();
    }
  }

  Future<String?> exportToExcel() async {
    try {
      final excel = excel_lib.Excel.createExcel();

      // Sheet 1: Applications
      final sheetName = 'Applications';
      excel.rename('Sheet1', sheetName);
      final appSheet = excel[sheetName];

      final headers = [
        'App ID',
        'Type',
        'Organization / University',
        'Role / Program / Scholarship',
        'Deadline',
        'Date Applied',
        'Status',
        'Resume Version Used',
        'Other Documents Submitted',
        'Options Chosen',
        'Application Link',
        'Contact / Referral',
        'Follow-up Date',
        'Steps Left',
        'Outcome / Notes',
      ];
      appSheet.appendRow(
        headers.map((h) => excel_lib.TextCellValue(h)).toList(),
      );

      for (var app in _applications) {
        final steps = _stepsCache[app.appId] ?? [];
        final remainingSteps = steps
            .where((s) => !s.isDone)
            .map((s) => s.stepText)
            .join('; ');

        appSheet.appendRow([
          excel_lib.TextCellValue(app.appId),
          excel_lib.TextCellValue(app.appType),
          excel_lib.TextCellValue(app.organization),
          excel_lib.TextCellValue(app.roleProgram ?? ''),
          excel_lib.TextCellValue(
            app.deadline != null
                ? app.deadline!.toIso8601String().split('T').first
                : '',
          ),
          excel_lib.TextCellValue(
            app.dateApplied != null
                ? app.dateApplied!.toIso8601String().split('T').first
                : '',
          ),
          excel_lib.TextCellValue(app.status),
          excel_lib.TextCellValue(app.resumeUsed ?? ''),
          excel_lib.TextCellValue(app.otherDocs ?? ''),
          excel_lib.TextCellValue(app.optionsChosen ?? ''),
          excel_lib.TextCellValue(app.applicationLink ?? ''),
          excel_lib.TextCellValue(app.contact ?? ''),
          excel_lib.TextCellValue(
            app.followUpDate != null
                ? app.followUpDate!.toIso8601String().split('T').first
                : '',
          ),
          excel_lib.TextCellValue(remainingSteps),
          excel_lib.TextCellValue(app.notes ?? ''),
        ]);
      }

      // Sheet 2: Steps
      final stepsSheet = excel['Steps'];
      stepsSheet.appendRow([
        excel_lib.TextCellValue('App ID'),
        excel_lib.TextCellValue('Organization'),
        excel_lib.TextCellValue('Step'),
        excel_lib.TextCellValue('Done (Yes/No)'),
      ]);

      for (var app in _applications) {
        final steps = _stepsCache[app.appId] ?? [];
        for (var step in steps) {
          stepsSheet.appendRow([
            excel_lib.TextCellValue(app.appId),
            excel_lib.TextCellValue(app.organization),
            excel_lib.TextCellValue(step.stepText),
            excel_lib.TextCellValue(step.isDone ? 'Yes' : 'No'),
          ]);
        }
      }

      final fileBytes = excel.encode();
      if (fileBytes == null) return null;

      String? outputPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Applications Export',
        fileName: 'Application_Tracker.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (outputPath != null) {
        if (!outputPath.toLowerCase().endsWith('.xlsx')) {
          outputPath += '.xlsx';
        }
        final file = File(outputPath);
        await file.writeAsBytes(fileBytes);
        return outputPath;
      }
    } catch (e) {
      _errorMessage = 'Export failed: $e';
      notifyListeners();
    }
    return null;
  }

  Future<void> openLink(String urlStr) async {
    try {
      final uri = Uri.parse(urlStr);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
