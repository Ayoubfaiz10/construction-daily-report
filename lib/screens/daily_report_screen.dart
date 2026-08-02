import 'dart:io';

import 'package:flutter/material.dart';

import '../data/database_helper.dart';
import '../services/image_service.dart';
import '../services/sync_service.dart';

class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  final TextEditingController _workersController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  double _progress = 50;
  int? _projectId;
  String _projectName = 'Loading...';
  String? _imagePath;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProject();
  }

  @override
  void dispose() {
    _workersController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadProject() async {
    final project = await DatabaseHelper.getFirstProject();
    if (!mounted) return;
    setState(() {
      _projectId = project?['id'] as int?;
      _projectName = project?['name'] as String? ?? 'Unknown Project';
    });
  }

  String get _todayLabel {
    final now = DateTime.now();
    final months = const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Future<void> _takePhoto() async {
    final path = await ImageService().pickAndCompressImage();
    if (path == null) return;
    if (!mounted) return;
    setState(() => _imagePath = path);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final workersText = _workersController.text.trim();
    final workersCount = int.tryParse(workersText);
    if (workersCount == null || workersCount <= 0) {
      _showSnackBar(
        'Please enter a valid workers count.',
        isError: true,
      );
      return;
    }

    final projectId = _projectId;
    if (projectId == null) {
      _showSnackBar(
        'No project available. Please set up a project first.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final reportId = await DatabaseHelper.insertDailyReport(
        projectId: projectId,
        reportDate: DateTime.now(),
        workersCount: workersCount,
        progressPercentage: _progress.round(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        syncStatus: 'pending',
      );

      if (_imagePath != null) {
        await DatabaseHelper.insertReportImage(reportId, _imagePath!);
      }

      // Attempt an immediate sync in the background.
      final int syncedCount = await SyncService().syncPendingReports();

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (syncedCount > 0) {
        _showSnackBar('Report synced online.');
        _clearForm();
      } else {
        _showSnackBar(
          'Report saved locally. Will sync when you are online.',
          isError: true,
        );
        _clearForm();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showSnackBar(
        'Failed to save the report. Please try again.',
        isError: true,
      );
    }
  }

  void _clearForm() {
    _workersController.clear();
    _notesController.clear();
    setState(() {
      _progress = 50;
      _imagePath = null;
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[800] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4EF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Workers On Site'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _workersController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 22),
                      decoration: InputDecoration(
                        hintText: 'e.g., 25',
                        prefixIcon: const Icon(Icons.engineering),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Progress Percentage'),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${_progress.round()}%',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Slider(
                            value: _progress,
                            min: 0,
                            max: 100,
                            divisions: 100,
                            label: '${_progress.round()}%',
                            onChanged: (value) =>
                                setState(() => _progress = value),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Notes / Daily Activity'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      maxLines: 6,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText:
                            'e.g., Concrete pour on Block B, 2 cranes operating...',
                        alignLabelWithHint: true,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Progress Photo'),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: _imagePath != null
                            ? Image.file(
                                File(_imagePath!),
                                fit: BoxFit.cover,
                                width: double.infinity,
                              )
                            : Container(
                                width: double.infinity,
                                color: const Color(0xFFE7E2D8),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.photo_camera_outlined,
                                      size: 56,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'No photo captured yet',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.tonalIcon(
                        onPressed: _isSubmitting ? null : _takePhoto,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text(
                          'Take Progress Photo',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSubmitting ? null : _submit,
        icon: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.cloud_upload),
        label: const Text(
          'Submit Daily Report',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.orange[800],
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.orange[800],
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.domain,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Report',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.grey[600],
                      letterSpacing: 1.2,
                    ),
              ),
              Text(
                _projectName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    _todayLabel,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0x0D000000),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }
}
