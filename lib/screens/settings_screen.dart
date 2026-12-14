import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_settings.dart';
import '../providers/tracker_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _serverController;
  late TextEditingController _dbController;
  late TextEditingController _userController;
  late TextEditingController _passController;
  late bool _windowsAuth;

  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<TrackerProvider>().settings;
    _serverController = TextEditingController(text: settings.server);
    _dbController = TextEditingController(text: settings.database);
    _userController = TextEditingController(text: settings.username);
    _passController = TextEditingController(text: settings.password);
    _windowsAuth = settings.windowsAuth;
  }

  @override
  void dispose() {
    _serverController.dispose();
    _dbController.dispose();
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final settings = AppSettings(
      server: _serverController.text.trim(),
      database: _dbController.text.trim(),
      windowsAuth: _windowsAuth,
      username: _userController.text.trim(),
      password: _passController.text.trim(),
    );

    final provider = context.read<TrackerProvider>();
    final success = await provider.testAndSaveSettings(settings);

    setState(() {
      _isTesting = false;
      _testSuccess = success;
      _testResult = success
          ? 'Successfully connected to SQL Server!'
          : 'Connection failed. Please check your server name and credentials.';
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final settings = AppSettings(
      server: _serverController.text.trim(),
      database: _dbController.text.trim(),
      windowsAuth: _windowsAuth,
      username: _userController.text.trim(),
      password: _passController.text.trim(),
    );

    final provider = context.read<TrackerProvider>();
    final success = await provider.testAndSaveSettings(settings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Settings saved and connection verified successfully!'
                : 'Settings saved, but connection test failed.',
          ),
          backgroundColor: success ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackerProvider>();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 720,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SQL Server Connection Settings',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1F3864),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Configure how Application Tracker connects to your local Microsoft SQL Server database.',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _serverController.text = r'localhost\SQLEXPRESS';
                              _dbController.text = 'ApplicationTracker';
                              _windowsAuth = true;
                            });
                          },
                          icon: const Icon(Icons.flash_on, size: 16),
                          label: const Text('Use Local SQLEXPRESS'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2A8C9E),
                            side: const BorderSide(color: Color(0xFF2A8C9E)),
                          ),
                        ),
                      ],
                    ),
                    if (provider.connectionFailed &&
                        provider.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                provider.errorMessage!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _serverController,
                      decoration: const InputDecoration(
                        labelText: 'Server Name / Address *',
                        hintText: r'e.g. localhost\SQLEXPRESS or .',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.dns_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Server is required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dbController,
                      decoration: const InputDecoration(
                        labelText: 'Database Name *',
                        hintText: 'ApplicationTracker',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.storage_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Database name is required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        title: const Text(
                          'Windows Authentication',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Use current Windows user credentials to connect to SQL Server',
                        ),
                        value: _windowsAuth,
                        activeTrackColor: const Color(0xFF2A8C9E),
                        onChanged: (val) => setState(() => _windowsAuth = val),
                      ),
                    ),
                    if (!_windowsAuth) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _userController,
                        decoration: const InputDecoration(
                          labelText: 'SQL Login Username *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'SQL Login Password *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (_testResult != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _testSuccess
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _testSuccess
                                ? Colors.green.withOpacity(0.3)
                                : Colors.red.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _testSuccess ? Icons.check_circle : Icons.cancel,
                              color: _testSuccess ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _testResult!,
                                style: TextStyle(
                                  color: _testSuccess
                                      ? Colors.green.shade800
                                      : Colors.red.shade800,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF2A8C9E),
                            side: const BorderSide(color: Color(0xFF2A8C9E)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          onPressed: _isTesting ? null : _testConnection,
                          icon: _isTesting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.bolt),
                          label: const Text('Test Connection'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1F3864),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          onPressed: _save,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Settings'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
