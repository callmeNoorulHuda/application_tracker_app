import 'dart:convert';
import 'dart:io';
import '../models/application.dart';
import '../models/application_step.dart';
import '../models/deadline_view.dart';
import '../models/app_settings.dart';

class DatabaseService {
  AppSettings? _settings;

  Future<AppSettings> getSettings() async {
    _settings ??= await AppSettings.load();
    return _settings!;
  }

  Future<void> saveSettings(AppSettings settings) async {
    _settings = settings;
    await settings.save();
  }

  Future<bool> testConnection() async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
try {
    \$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
    \$conn.Open()
    \$cmd = \$conn.CreateCommand()
    \$cmd.CommandText = "SELECT 1"
    \$res = \$cmd.ExecuteScalar()
    \$conn.Close()
    Write-Output "SUCCESS"
} catch {
    Write-Error \$_
    exit 1
}
''';
    final result = await _runPowerShell(psScript);
    return result.exitCode == 0 && result.stdout.toString().contains('SUCCESS');
  }

  Future<List<Application>> fetchApplications() async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "SELECT * FROM dbo.Applications ORDER BY Deadline ASC, CreatedAt DESC"
\$adapter = New-Object System.Data.SqlClient.SqlDataAdapter(\$cmd)
\$ds = New-Object System.Data.DataSet
\$adapter.Fill(\$ds) | Out-Null
\$conn.Close()
\$dt = \$ds.Tables[0]
\$list = @()
foreach (\$row in \$dt.Rows) {
    \$map = @{}
    foreach (\$col in \$dt.Columns) {
        \$val = \$row[\$col.ColumnName]
        if (\$val -is [DateTime]) {
            \$map[\$col.ColumnName] = \$val.ToString("yyyy-MM-ddTHH:mm:ss")
        } elseif (\$null -eq \$val -or \$val -is [DBNull]) {
            \$map[\$col.ColumnName] = \$null
        } else {
            \$map[\$col.ColumnName] = \$val.ToString()
        }
    }
    \$list += \$map
}
\$json = \$list | ConvertTo-Json -Depth 3 -Compress
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes(\$json))
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to fetch applications: ${result.stderr}');
    }
    final output = result.stdout.toString().trim();
    if (output.isEmpty || output == 'null') return [];
    final decoded = jsonDecode(output);
    if (decoded is List) {
      return decoded.map((e) => Application.fromJson(e)).toList();
    } else if (decoded is Map) {
      return [Application.fromJson(decoded.cast<String, dynamic>())];
    }
    return [];
  }

  Future<List<ApplicationStep>> fetchSteps(String appId) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "SELECT StepId, AppId, StepText, IsDone FROM dbo.ApplicationSteps WHERE AppId = @AppId ORDER BY StepId ASC"
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${appId.replaceAll('"', '`"')}"))) | Out-Null
\$adapter = New-Object System.Data.SqlClient.SqlDataAdapter(\$cmd)
\$ds = New-Object System.Data.DataSet
\$adapter.Fill(\$ds) | Out-Null
\$conn.Close()
\$dt = \$ds.Tables[0]
\$list = @()
foreach (\$row in \$dt.Rows) {
    \$map = @{}
    foreach (\$col in \$dt.Columns) {
        \$val = \$row[\$col.ColumnName]
        if (\$null -eq \$val -or \$val -is [DBNull]) {
            \$map[\$col.ColumnName] = \$null
        } else {
            \$map[\$col.ColumnName] = \$val
        }
    }
    \$list += \$map
}
\$json = \$list | ConvertTo-Json -Depth 3 -Compress
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes(\$json))
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to fetch steps: ${result.stderr}');
    }
    final output = result.stdout.toString().trim();
    if (output.isEmpty || output == 'null') return [];
    final decoded = jsonDecode(output);
    if (decoded is List) {
      return decoded.map((e) => ApplicationStep.fromJson(e)).toList();
    } else if (decoded is Map) {
      return [ApplicationStep.fromJson(decoded.cast<String, dynamic>())];
    }
    return [];
  }

  Future<List<DeadlineView>> fetchDeadlines() async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "SELECT * FROM dbo.vw_Deadlines ORDER BY CASE WHEN Deadline IS NULL THEN 1 ELSE 0 END, Deadline ASC"
\$adapter = New-Object System.Data.SqlClient.SqlDataAdapter(\$cmd)
\$ds = New-Object System.Data.DataSet
\$adapter.Fill(\$ds) | Out-Null
\$conn.Close()
\$dt = \$ds.Tables[0]
\$list = @()
foreach (\$row in \$dt.Rows) {
    \$map = @{}
    foreach (\$col in \$dt.Columns) {
        \$val = \$row[\$col.ColumnName]
        if (\$val -is [DateTime]) {
            \$map[\$col.ColumnName] = \$val.ToString("yyyy-MM-ddTHH:mm:ss")
        } elseif (\$null -eq \$val -or \$val -is [DBNull]) {
            \$map[\$col.ColumnName] = \$null
        } else {
            \$map[\$col.ColumnName] = \$val.ToString()
        }
    }
    \$list += \$map
}
\$json = \$list | ConvertTo-Json -Depth 3 -Compress
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes(\$json))
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to fetch deadlines view: ${result.stderr}');
    }
    final output = result.stdout.toString().trim();
    if (output.isEmpty || output == 'null') return [];
    final decoded = jsonDecode(output);
    if (decoded is List) {
      return decoded.map((e) => DeadlineView.fromJson(e)).toList();
    } else if (decoded is Map) {
      return [DeadlineView.fromJson(decoded.cast<String, dynamic>())];
    }
    return [];
  }

  Future<void> saveApplication(
    Application app, {
    List<String>? initialSteps,
  }) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;

    final fullScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$tran = \$conn.BeginTransaction()
try {
    \$cmd = \$conn.CreateCommand()
    \$cmd.Transaction = \$tran
    
    \$cmd.CommandText = "SELECT COUNT(1) FROM dbo.Applications WHERE AppId = @AppId"
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${app.appId}"))) | Out-Null
    \$exists = [int]\$cmd.ExecuteScalar()

    if (\$exists -gt 0) {
        \$cmd.CommandText = "UPDATE dbo.Applications SET AppType=@AppType, Organization=@Organization, RoleProgram=@RoleProgram, Deadline=@Deadline, DateApplied=@DateApplied, Status=@Status, ResumeUsed=@ResumeUsed, OtherDocs=@OtherDocs, OptionsChosen=@OptionsChosen, ApplicationLink=@ApplicationLink, Contact=@Contact, FollowUpDate=@FollowUpDate, Notes=@Notes WHERE AppId=@AppId"
    } else {
        \$cmd.CommandText = "INSERT INTO dbo.Applications (AppId, AppType, Organization, RoleProgram, Deadline, DateApplied, Status, ResumeUsed, OtherDocs, OptionsChosen, ApplicationLink, Contact, FollowUpDate, Notes, CreatedAt) VALUES (@AppId, @AppType, @Organization, @RoleProgram, @Deadline, @DateApplied, @Status, @ResumeUsed, @OtherDocs, @OptionsChosen, @ApplicationLink, @Contact, @FollowUpDate, @Notes, SYSDATETIME())"
    }

    \$cmd.Parameters.Clear() | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${app.appId}"))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppType", "${app.appType.replaceAll('"', '`"')}"))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@Organization", "${app.organization.replaceAll('"', '`"')}"))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@RoleProgram", ${app.roleProgram != null ? '"' + app.roleProgram!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@Deadline", ${app.deadline != null ? '[datetime]"' + app.deadline!.toIso8601String().split('T').first + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@DateApplied", ${app.dateApplied != null ? '[datetime]"' + app.dateApplied!.toIso8601String().split('T').first + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@Status", "${app.status.replaceAll('"', '`"')}"))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@ResumeUsed", ${app.resumeUsed != null ? '"' + app.resumeUsed!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@OtherDocs", ${app.otherDocs != null ? '"' + app.otherDocs!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@OptionsChosen", ${app.optionsChosen != null ? '"' + app.optionsChosen!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@ApplicationLink", ${app.applicationLink != null ? '"' + app.applicationLink!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@Contact", ${app.contact != null ? '"' + app.contact!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@FollowUpDate", ${app.followUpDate != null ? '[datetime]"' + app.followUpDate!.toIso8601String().split('T').first + '"' : '[DBNull]::Value'}))) | Out-Null
    \$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@Notes", ${app.notes != null ? '"' + app.notes!.replaceAll('"', '`"') + '"' : '[DBNull]::Value'}))) | Out-Null

    \$cmd.ExecuteNonQuery() | Out-Null

    if (\$exists -eq 0) {
        ${initialSteps != null ? initialSteps.map((s) => '''
        \$stepCmd = \$conn.CreateCommand()
        \$stepCmd.Transaction = \$tran
        \$stepCmd.CommandText = "INSERT INTO dbo.ApplicationSteps (AppId, StepText, IsDone) VALUES (@AppId, @StepText, 0)"
        \$stepCmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${app.appId}"))) | Out-Null
        \$stepCmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@StepText", "${s.replaceAll('"', '`"')}"))) | Out-Null
        \$stepCmd.ExecuteNonQuery() | Out-Null
        ''').join('\n') : ''}
    }

    \$tran.Commit()
    \$conn.Close()
    Write-Output "SUCCESS"
} catch {
    \$tran.Rollback()
    \$conn.Close()
    Write-Error \$_
    exit 1
}
''';

    final result = await _runPowerShell(fullScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to save application: ${result.stderr}');
    }
  }

  Future<void> deleteApplication(String appId) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "DELETE FROM dbo.Applications WHERE AppId = @AppId"
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${appId.replaceAll('"', '`"')}"))) | Out-Null
\$cmd.ExecuteNonQuery() | Out-Null
\$conn.Close()
Write-Output "SUCCESS"
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to delete application: ${result.stderr}');
    }
  }

  Future<void> updateStepDone(int stepId, bool isDone) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "UPDATE dbo.ApplicationSteps SET IsDone = @IsDone WHERE StepId = @StepId"
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@IsDone", ${isDone ? 1 : 0}))) | Out-Null
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@StepId", $stepId))) | Out-Null
\$cmd.ExecuteNonQuery() | Out-Null
\$conn.Close()
Write-Output "SUCCESS"
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to update step: ${result.stderr}');
    }
  }

  Future<void> addStep(String appId, String stepText) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "INSERT INTO dbo.ApplicationSteps (AppId, StepText, IsDone) VALUES (@AppId, @StepText, 0)"
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@AppId", "${appId.replaceAll('"', '`"')}"))) | Out-Null
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@StepText", "${stepText.replaceAll('"', '`"')}"))) | Out-Null
\$cmd.ExecuteNonQuery() | Out-Null
\$conn.Close()
Write-Output "SUCCESS"
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to add step: ${result.stderr}');
    }
  }

  Future<void> deleteStep(int stepId) async {
    final settings = await getSettings();
    final connStr = settings.connectionString;
    final psScript =
        '''
\$ErrorActionPreference = 'Stop'
\$conn = New-Object System.Data.SqlClient.SqlConnection("${connStr.replaceAll('"', '`"')}")
\$conn.Open()
\$cmd = \$conn.CreateCommand()
\$cmd.CommandText = "DELETE FROM dbo.ApplicationSteps WHERE StepId = @StepId"
\$cmd.Parameters.Add((New-Object System.Data.SqlClient.SqlParameter("@StepId", $stepId))) | Out-Null
\$cmd.ExecuteNonQuery() | Out-Null
\$conn.Close()
Write-Output "SUCCESS"
''';
    final result = await _runPowerShell(psScript);
    if (result.exitCode != 0) {
      throw Exception('Failed to delete step: ${result.stderr}');
    }
  }

  Future<ProcessResult> _runPowerShell(String script) async {
    // Write script to a temporary file to avoid command-line length/escaping issues
    final tempDir = Directory.systemTemp;
    final tempFile = File(
      '${tempDir.path}/tracker_query_${DateTime.now().millisecondsSinceEpoch}.ps1',
    );
    await tempFile.writeAsString(script, encoding: utf8);

    try {
      final result = await Process.run('powershell.exe', [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        tempFile.path,
      ], runInShell: true);
      return result;
    } finally {
      try {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }
}
