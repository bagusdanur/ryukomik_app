import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/bug_report_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/bug_report_model.dart';

class BugReportPage extends StatefulWidget {
  const BugReportPage({super.key});

  @override
  State<BugReportPage> createState() => _BugReportPageState();
}

class _BugReportPageState extends State<BugReportPage> {
  final BugReportService bugReportService = const BugReportService();
  final AuthService authService = const AuthService();
  List<BugReportModel> reports = const [];
  bool loading = true;
  bool authLoading = false;
  String? message;

  bool get signedIn => authService.currentUser != null;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (!signedIn) {
      setState(() {
        loading = false;
        reports = const [];
      });
      return;
    }

    setState(() {
      loading = true;
      message = null;
    });

    try {
      final data = await bugReportService.getReports();
      if (!mounted) return;
      setState(() {
        reports = data;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        message = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        message = 'Bug report gagal dimuat.';
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    if (authLoading) return;
    setState(() {
      authLoading = true;
    });

    try {
      await authService.signInWithGoogle();
      if (!mounted) return;
      await _loadReports();
    } catch (_) {
      if (!mounted) return;
      _showMessage('Login gagal. Coba lagi sebentar.');
    } finally {
      if (mounted) {
        setState(() {
          authLoading = false;
        });
      }
    }
  }

  Future<void> _openCreateSheet() async {
    final created = await Navigator.push<BugReportModel>(
      context,
      MaterialPageRoute(builder: (_) => const BugReportCreatePage()),
    );

    if (created == null || !mounted) return;
    setState(() {
      reports = [created, ...reports];
    });
    _showMessage('Bug report terkirim. Makasih sudah bantu ngetes.');
  }

  @override
  Widget build(BuildContext context) {
    final stats = BugReportStatsModel.fromReports(reports);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: signedIn
          ? FloatingActionButton.extended(
              onPressed: _openCreateSheet,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textPrimary,
              icon: const Icon(Icons.bug_report_rounded),
              label: const Text(
                'Report',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: _loadReports,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSizes.paddingXL,
              AppSizes.paddingL,
              AppSizes.paddingXL,
              96,
            ),
            children: [
              _BugReportHeader(
                onBack: () => Navigator.pop(context),
                onRefresh: loading ? null : _loadReports,
              ),
              const SizedBox(height: AppSizes.paddingXL),
              if (!signedIn)
                _LoginRequiredCard(
                  loading: authLoading,
                  onLogin: _signInWithGoogle,
                )
              else ...[
                const _SectionTitle('Bug Reports overview'),
                const SizedBox(height: AppSizes.paddingM),
                _BugStatsGrid(stats: stats),
                if (message != null) ...[
                  const SizedBox(height: AppSizes.paddingM),
                  _StatusMessage(text: message!),
                ],
                const SizedBox(height: AppSizes.paddingXL),
                _ReportsList(loading: loading, reports: reports),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

class _BugReportHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onRefresh;

  const _BugReportHeader({required this.onBack, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Kembali',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: AppSizes.paddingS),
        const Expanded(
          child: Text(
            'Bug Reports',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Refresh',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _BugStatsGrid extends StatelessWidget {
  final BugReportStatsModel stats;

  const _BugStatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: AppSizes.paddingM,
      mainAxisSpacing: AppSizes.paddingM,
      childAspectRatio: 2.05,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _BugStatCard(label: 'Open', value: stats.open, color: Colors.green),
        _BugStatCard(
          label: 'In progress',
          value: stats.inProgress,
          color: Colors.orange,
        ),
        _BugStatCard(
          label: 'Resolved',
          value: stats.resolved,
          color: Colors.blue,
        ),
        _BugStatCard(label: 'Closed', value: stats.closed, color: Colors.grey),
      ],
    );
  }
}

class _BugStatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _BugStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.paddingM,
        vertical: AppSizes.paddingS + 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: color.withValues(alpha: 0.85), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color.withValues(alpha: 0.88),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$value',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportsList extends StatelessWidget {
  final bool loading;
  final List<BugReportModel> reports;

  const _ReportsList({required this.loading, required this.reports});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.only(top: AppSizes.paddingXL),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (reports.isEmpty) {
      return const _EmptyBugReports();
    }

    return Column(
      children: [
        for (final report in reports) ...[
          _BugReportCard(report: report),
          const SizedBox(height: AppSizes.paddingM),
        ],
      ],
    );
  }
}

class _BugReportCard extends StatelessWidget {
  final BugReportModel report;

  const _BugReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(report.status);

    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: statusColor.withValues(alpha: 0.42)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: 4,
              height: report.screenshotUrl.isEmpty ? 104 : 92,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.paddingS),
                    Text(
                      '#${report.id.length > 5 ? report.id.substring(0, 5).toUpperCase() : report.id.toUpperCase()}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _timeAgo(report.createdAt),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingS),
                Wrap(
                  spacing: AppSizes.paddingS,
                  runSpacing: AppSizes.paddingXS,
                  children: [
                    _Pill(
                      label: _statusLabel(report.status),
                      color: statusColor,
                    ),
                    _Pill(
                      label: _severityLabel(report.severity),
                      color: _severityColor(report.severity),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.paddingS),
                Text(
                  report.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingS),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (report.deviceInfo.isNotEmpty) ...[
                      _InfoChip(
                        icon: Icons.phone_android_rounded,
                        text: _shortDeviceInfo(report.deviceInfo),
                      ),
                      const SizedBox(height: AppSizes.paddingXS),
                    ],
                    if (report.appVersion.isNotEmpty)
                      _InfoChip(
                        icon: Icons.android_rounded,
                        text: report.appVersion,
                      ),
                  ],
                ),
                if (report.adminNote.isNotEmpty) ...[
                  const SizedBox(height: AppSizes.paddingS),
                  _AdminNote(note: report.adminNote),
                ],
              ],
            ),
          ),
          if (report.screenshotUrl.isNotEmpty) ...[
            const SizedBox(width: AppSizes.paddingS),
            _ScreenshotThumb(url: report.screenshotUrl),
          ],
        ],
      ),
    );
  }
}

class BugReportCreatePage extends StatefulWidget {
  const BugReportCreatePage({super.key});

  @override
  State<BugReportCreatePage> createState() => _BugReportCreatePageState();
}

class _BugReportCreatePageState extends State<BugReportCreatePage> {
  final BugReportService bugReportService = const BugReportService();
  final ImagePicker imagePicker = ImagePicker();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  XFile? selectedImage;
  String severity = 'medium';
  bool submitting = false;
  bool uploadingImage = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 78,
      maxWidth: 1600,
    );

    if (image == null || !mounted) return;
    setState(() {
      selectedImage = image;
    });
  }

  Future<void> _submit() async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    if (title.length < 3) {
      _showError('Judul bug minimal 3 karakter.');
      return;
    }
    if (description.length < 8) {
      _showError('Detail masalah minimal 8 karakter.');
      return;
    }
    if (submitting) return;

    setState(() {
      submitting = true;
    });

    try {
      var screenshotUrl = '';
      final image = selectedImage;

      if (image != null) {
        setState(() {
          uploadingImage = true;
        });
        screenshotUrl = await bugReportService.uploadScreenshot(image.path);
      }

      final report = await bugReportService.createReport(
        title: title,
        description: description,
        severity: severity,
        screenshotUrl: screenshotUrl,
      );

      if (!mounted) return;
      Navigator.pop(context, report);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Report bug gagal dikirim.');
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
          uploadingImage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = selectedImage;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.paddingXL,
            AppSizes.paddingL,
            AppSizes.paddingXL,
            AppSizes.paddingXL,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: submitting ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: AppSizes.paddingS),
                const Expanded(
                  child: Text(
                    'Laporkan Bug',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingXL + 10),
            _ReportTextField(
              controller: titleController,
              hintText: 'Judul bug',
              minLines: 1,
              maxLines: 1,
            ),
            const SizedBox(height: AppSizes.paddingL),
            _ReportTextField(
              controller: descriptionController,
              hintText: 'Jelaskan masalahnya',
              minLines: 5,
              maxLines: 8,
            ),
            const SizedBox(height: AppSizes.paddingXL),
            const _FormLabel('Prioritas'),
            const SizedBox(height: AppSizes.paddingM),
            Wrap(
              spacing: AppSizes.paddingS,
              runSpacing: AppSizes.paddingS,
              children: [
                _PriorityChip(
                  label: 'Rendah',
                  value: 'low',
                  selectedValue: severity,
                  onSelected: _setSeverity,
                ),
                _PriorityChip(
                  label: 'Sedang',
                  value: 'medium',
                  selectedValue: severity,
                  onSelected: _setSeverity,
                ),
                _PriorityChip(
                  label: 'Tinggi',
                  value: 'high',
                  selectedValue: severity,
                  onSelected: _setSeverity,
                ),
                _PriorityChip(
                  label: 'Kritis',
                  value: 'critical',
                  selectedValue: severity,
                  onSelected: _setSeverity,
                ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingXL),
            const _FormLabel('Screenshot (opsional)'),
            const SizedBox(height: AppSizes.paddingM),
            InkWell(
              onTap: submitting ? null : _pickImage,
              borderRadius: BorderRadius.circular(AppSizes.radiusL),
              child: Container(
                height: image == null ? 210 : 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppSizes.radiusL),
                  border: Border.all(color: AppColors.textMuted, width: 1.4),
                ),
                clipBehavior: Clip.antiAlias,
                child: image == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_rounded,
                            color: AppColors.secondary,
                            size: 48,
                          ),
                          SizedBox(height: AppSizes.paddingM),
                          Text(
                            'Pilih gambar',
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(File(image.path), fit: BoxFit.cover),
                          Positioned(
                            top: AppSizes.paddingS,
                            right: AppSizes.paddingS,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.readerBlack.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: IconButton(
                                tooltip: 'Hapus gambar',
                                onPressed: submitting
                                    ? null
                                    : () => setState(() {
                                        selectedImage = null;
                                      }),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: AppSizes.paddingXL + 10),
            FilledButton(
              onPressed: submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size.fromHeight(58),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                uploadingImage
                    ? 'Mengupload gambar...'
                    : submitting
                    ? 'Mengirim...'
                    : 'Kirim',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setSeverity(String value) {
    setState(() {
      severity = value;
    });
  }

  void _showError(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: AppColors.surface,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _ReportTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final int minLines;
  final int maxLines;

  const _ReportTextField({
    required this.controller,
    required this.hintText,
    required this.minLines,
    required this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      textInputAction: maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSizes.paddingXL,
          vertical: AppSizes.paddingL,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          borderSide: const BorderSide(color: AppColors.textMuted, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String text;

  const _FormLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  final String label;
  final String value;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  const _PriorityChip({
    required this.label,
    required this.value,
    required this.selectedValue,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == selectedValue;

    return ChoiceChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) => onSelected(value),
      backgroundColor: AppColors.background,
      selectedColor: AppColors.surfaceAlt,
      side: BorderSide(
        color: selected ? AppColors.secondary : AppColors.border,
        width: 1.2,
      ),
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingM),
      labelStyle: TextStyle(
        color: selected ? AppColors.textSecondary : AppColors.textMuted,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _BugReportFormSheet extends StatefulWidget {
  const _BugReportFormSheet();

  @override
  State<_BugReportFormSheet> createState() => _BugReportFormSheetState();
}

class _BugReportFormSheetState extends State<_BugReportFormSheet> {
  final BugReportService bugReportService = const BugReportService();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  String severity = 'low';
  bool submitting = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    if (title.length < 3 || description.length < 8 || submitting) return;

    setState(() {
      submitting = true;
    });

    try {
      final report = await bugReportService.createReport(
        title: title,
        description: description,
        severity: severity,
      );
      if (!mounted) return;
      Navigator.pop(context, report);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Bug report gagal dikirim.');
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.paddingXL,
          AppSizes.paddingL,
          AppSizes.paddingXL,
          AppSizes.paddingXL,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 54,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              const Text(
                'Report Bug',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingS),
              const Text(
                'Jelaskan bug sejelas mungkin supaya admin cepat cek.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSizes.paddingL),
              TextField(
                controller: titleController,
                textInputAction: TextInputAction.next,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Judul bug',
                  hintText: 'Contoh: Gambar chapter tidak muncul',
                ),
              ),
              const SizedBox(height: AppSizes.paddingM),
              TextField(
                controller: descriptionController,
                minLines: 4,
                maxLines: 7,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Detail bug',
                  hintText: 'Tulis langkah, halaman, dan apa yang terjadi.',
                ),
              ),
              const SizedBox(height: AppSizes.paddingM),
              Wrap(
                spacing: AppSizes.paddingS,
                children: [
                  for (final item in const ['low', 'medium', 'high'])
                    ChoiceChip(
                      selected: severity == item,
                      label: Text(item.toUpperCase()),
                      onSelected: (_) => setState(() => severity = item),
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.paddingXL),
              FilledButton.icon(
                onPressed: submitting ? null : _submit,
                icon: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(submitting ? 'Mengirim...' : 'Kirim Report'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showError(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value), backgroundColor: AppColors.surface),
    );
  }
}

class _LoginRequiredCard extends StatelessWidget {
  final bool loading;
  final VoidCallback onLogin;

  const _LoginRequiredCard({required this.loading, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingXL),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusXL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.bug_report_outlined,
            color: AppColors.primary,
            size: 54,
          ),
          const SizedBox(height: AppSizes.paddingL),
          const Text(
            'Login untuk kirim bug report',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSizes.paddingS),
          const Text(
            'Report perlu akun supaya admin bisa tracking dan memberi status.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSizes.paddingXL),
          FilledButton.icon(
            onPressed: loading ? null : onLogin,
            icon: const Icon(Icons.login_rounded),
            label: Text(loading ? 'Membuka login...' : 'Login Google'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 17),
          const SizedBox(width: AppSizes.paddingS),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScreenshotThumb extends StatelessWidget {
  final String url;

  const _ScreenshotThumb({required this.url});

  @override
  Widget build(BuildContext context) {
    final target = _firstImageUrl(url);

    return InkWell(
      onTap: target == null ? null : () => _openExternalImage(target),
      borderRadius: BorderRadius.circular(AppSizes.radiusM),
      child: Container(
        width: 66,
        height: 92,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.open_in_new_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            SizedBox(height: 6),
            Text(
              'Buka',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _firstImageUrl(String value) {
    final urls = value
        .split('|')
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList(growable: false);

    return urls.isEmpty ? null : urls.first;
  }

  static Future<void> _openExternalImage(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _AdminNote extends StatelessWidget {
  final String note;

  const _AdminNote({required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingM),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
      ),
      child: Text(
        'Admin: $note',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w800,
          height: 1.35,
        ),
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  final String text;

  const _StatusMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: AppColors.textSecondary));
  }
}

class _EmptyBugReports extends StatelessWidget {
  const _EmptyBugReports();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSizes.paddingXL),
      child: Column(
        children: [
          Icon(Icons.bug_report_outlined, color: AppColors.textMuted, size: 52),
          SizedBox(height: AppSizes.paddingM),
          Text(
            'Belum ada bug report.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

Color _statusColor(String status) {
  return switch (status) {
    'in_progress' => Colors.orange,
    'resolved' => Colors.blue,
    'closed' => Colors.grey,
    _ => Colors.green,
  };
}

String _statusLabel(String status) {
  return switch (status) {
    'in_progress' => 'IN PROGRESS',
    'resolved' => 'RESOLVED',
    'closed' => 'CLOSED',
    _ => 'OPEN',
  };
}

String _severityLabel(String severity) {
  return switch (severity) {
    'critical' => 'KRITIS',
    'high' => 'TINGGI',
    'medium' => 'SEDANG',
    _ => 'RENDAH',
  };
}

String _shortDeviceInfo(String value) {
  final androidIndex = value.indexOf('Android ');
  if (androidIndex >= 0) {
    final normalized = value.substring(androidIndex + 8).trim();
    final firstSpace = normalized.indexOf(' ');
    if (firstSpace > 0) return 'Android ${normalized.substring(0, firstSpace)}';
    return 'Android $normalized';
  }

  return value.length > 22 ? '${value.substring(0, 22)}...' : value;
}

Color _severityColor(String severity) {
  return switch (severity) {
    'critical' => AppColors.primary,
    'high' => Colors.redAccent,
    'medium' => Colors.orange,
    _ => Colors.green,
  };
}

String _timeAgo(DateTime value) {
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
  if (diff.inDays < 1) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}
