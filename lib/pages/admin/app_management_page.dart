import 'package:flutter/material.dart';
import '../../core/services/app_backend_service.dart';
import '../../core/widgets/app_error_state.dart';

class AppManagementPage extends StatefulWidget {
  final int initialTab;
  const AppManagementPage({super.key, this.initialTab = 0});
  @override
  State<AppManagementPage> createState() => _AppManagementPageState();
}

class _AppManagementPageState extends State<AppManagementPage> {
  static const api = AppBackendService();
  List<Map<String, dynamic>> requests = [], announcements = [], links = [];
  Map<String, dynamic>? config;
  bool loading = true;
  bool busy = false;
  String? error;
  String filter = 'pending';
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await Future.wait([
        api.request('/admin/premium/requests', auth: true),
        api.request('/admin/announcements', auth: true),
        api.request('/admin/premium/links', auth: true),
        api.request('/config', auth: true),
      ]);
      if (!mounted) return;
      setState(() {
        requests = List<Map<String, dynamic>>.from(r[0]['data'] as List);
        announcements = List<Map<String, dynamic>>.from(r[1]['data'] as List);
        links = List<Map<String, dynamic>>.from(r[2]['data'] as List);
        config = r[3];
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is AppBackendException ? e.message : 'Data gagal dimuat.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> _action(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
    });
    try {
      await action();
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AppBackendException ? e.message : 'Aksi gagal. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> _proof(Map<String, dynamic> row) async {
    await _action(() async {
      final bytes = await api.proof(row['id'] as String);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bukti Pembayaran'),
          content: SizedBox(
            width: double.maxFinite,
            child: InteractiveViewer(
              child: Image.memory(
                bytes,
                errorBuilder: (_, error, stack) =>
                    const Text('Gambar tidak dapat dibuka.'),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _review(Map<String, dynamic> row, bool approve) async {
    final reason = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approve ? 'Setujui pembayaran?' : 'Tolak pembayaran?'),
        content: approve
            ? Text(
                'Pastikan mutasi pembayaran Rp${row['amount']} sudah cocok dengan bukti. Premium ${row['duration_days']} hari akan diaktifkan.',
              )
            : TextField(
                controller: reason,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Alasan penolakan',
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (approve || reason.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: Text(approve ? 'Setujui' : 'Tolak'),
          ),
        ],
      ),
    );
    final reasonText = reason.text;
    reason.dispose();
    if (accepted != true || !mounted) return;
    await _action(() async {
      await api.request(
        '/admin/premium/requests/${row['id']}/review',
        auth: true,
        body: {'action': approve ? 'approve' : 'reject', 'reason': reasonText},
      );
    });
  }

  Future<void> _editAnnouncement([Map<String, dynamic>? row]) async {
    final title = TextEditingController(text: row?['title']?.toString());
    final message = TextEditingController(text: row?['message']?.toString());
    var audience = row?['audience'] as String? ?? 'all';
    var state = row?['status'] as String? ?? 'draft';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Pengumuman'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Judul'),
                ),
                TextField(
                  controller: message,
                  maxLength: 3000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'Pesan'),
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: audience,
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('Semua pengguna'),
                    ),
                    DropdownMenuItem(
                      value: 'signed_in',
                      child: Text('Pengguna login'),
                    ),
                  ],
                  onChanged: (v) => update(() {
                    audience = v!;
                  }),
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: state,
                  items: const [
                    DropdownMenuItem(value: 'draft', child: Text('Draft')),
                    DropdownMenuItem(
                      value: 'published',
                      child: Text('Terbitkan'),
                    ),
                    DropdownMenuItem(
                      value: 'archived',
                      child: Text('Arsipkan'),
                    ),
                  ],
                  onChanged: (v) => update(() {
                    state = v!;
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isNotEmpty &&
                    message.text.trim().isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Preview'),
            ),
          ],
        ),
      ),
    );
    final body = {
      if (row != null) 'id': row['id'],
      if (row != null) 'revision': row['revision'],
      'title': title.text,
      'message': message.text,
      'audience': audience,
      'status': state,
    };
    title.dispose();
    message.dispose();
    if (accepted != true || !mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(body['title'] as String),
        content: SingleChildScrollView(
          child: Text(
            '${body['message']}\n\nPenerima: $audience\nStatus: $state',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (save == true && mounted) {
      await _action(() async {
        await api.request('/admin/announcements', auth: true, body: body);
      });
    }
  }

  Future<void> _editConfig() async {
    final fields = [
      'minimum_version',
      'latest_version',
      'update_url',
      'message',
    ];
    final controls = {
      for (final key in fields)
        key: TextEditingController(text: config![key]?.toString()),
    };
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfigurasi Update'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final key in fields)
                TextField(
                  controller: controls[key],
                  decoration: InputDecoration(
                    labelText: switch (key) {
                      'minimum_version' => 'Versi minimum',
                      'latest_version' => 'Versi terbaru',
                      'update_url' => 'URL download',
                      _ => 'Pesan update',
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Preview'),
          ),
        ],
      ),
    );
    final body = <String, dynamic>{
      'revision': config!['revision'],
      for (final key in fields) key: controls[key]!.text,
    };
    for (final control in controls.values) {
      control.dispose();
    }
    if (accepted != true || !mounted) return;
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Force Update'),
        content: Text(
          'Versi di bawah ${body['minimum_version']} akan diblokir setelah pengecekan update.\nVersi terbaru: ${body['latest_version']}\nDownload: ${body['update_url']}\n\n${body['message']}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (save == true && mounted) {
      await _action(() async {
        await api.request('/admin/config', auth: true, body: body);
      });
    }
  }

  Widget _list(List<Widget> children) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: children,
    ),
  );
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    initialIndex: widget.initialTab,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Pengelolaan Aplikasi'),
        bottom: const TabBar(
          isScrollable: true,
          tabs: [
            Tab(text: 'Request Premium'),
            Tab(text: 'Pengumuman'),
            Tab(text: 'Premium Web'),
            Tab(text: 'Update APK'),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? AppErrorState(title: error!, onRetry: _load)
          : TabBarView(
              children: [
                _list([
                  DropdownButton<String>(
                    value: filter,
                    items: [
                      for (final value in [
                        'pending',
                        'approved',
                        'rejected',
                        'all',
                      ])
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (v) => setState(() {
                      filter = v!;
                    }),
                  ),
                  const Text(
                    '100 permintaan terbaru. Periksa bukti dan mutasi sebelum menyetujui.',
                  ),
                  for (final row in requests.where(
                    (r) => filter == 'all' || r['status'] == filter,
                  ))
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row['user_name'] as String),
                            Text(
                              'Rp${row['amount']} · ${row['duration_days']} hari · ${row['status']}',
                            ),
                            Text('${row['created_at']}'),
                            if (row['decision_reason'] != '')
                              Text('${row['decision_reason']}'),
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: busy ? null : () => _proof(row),
                                  child: const Text('Lihat Bukti'),
                                ),
                                if (row['status'] == 'pending') ...[
                                  FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () => _review(row, true),
                                    child: const Text('Setujui'),
                                  ),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => _review(row, false),
                                    child: const Text('Tolak'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (requests
                      .where((r) => filter == 'all' || r['status'] == filter)
                      .isEmpty)
                    const Text('Tidak ada permintaan.'),
                ]),
                _list([
                  FilledButton.icon(
                    onPressed: busy ? null : () => _editAnnouncement(),
                    icon: const Icon(Icons.add),
                    label: const Text('Buat Pengumuman'),
                  ),
                  for (final row in announcements)
                    Card(
                      child: ListTile(
                        title: Text(row['title'] as String),
                        subtitle: Text('${row['status']} · ${row['audience']}'),
                        trailing: const Icon(Icons.edit),
                        onTap: busy ? null : () => _editAnnouncement(row),
                      ),
                    ),
                  if (announcements.isEmpty)
                    const Text('Belum ada pengumuman.'),
                ]),
                _list([
                  const Text(
                    '100 hubungan terbaru. Premium web tetap aktif; APK mengikuti masa aktif akun web.',
                  ),
                  for (final row in links)
                    Card(
                      child: ListTile(
                        title: Text('APK: ${row['app_user_id']}'),
                        subtitle: Text(
                          'Web: ${row['web_user_id']}\n${row['linked_at']}',
                        ),
                      ),
                    ),
                  if (links.isEmpty) const Text('Belum ada akun terhubung.'),
                ]),
                _list([
                  Text('Versi minimum: ${config?['minimum_version']}'),
                  Text('Versi terbaru: ${config?['latest_version']}'),
                  Text('${config?['update_url']}'),
                  Text('${config?['message']}'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : _editConfig,
                    child: const Text('Ubah Konfigurasi'),
                  ),
                ]),
              ],
            ),
    ),
  );
}
