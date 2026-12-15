import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/app_backend_service.dart';
import '../../core/services/premium_service.dart';
import '../../core/widgets/app_error_state.dart';
import '../../core/widgets/app_cached_image.dart';

class PremiumPurchasePage extends StatefulWidget {
  const PremiumPurchasePage({super.key});
  @override
  State<PremiumPurchasePage> createState() => _PremiumPurchasePageState();
}

class _PremiumPurchasePageState extends State<PremiumPurchasePage> {
  List<Map<String, dynamic>> packages = [], requests = [];
  bool loading = true, busy = false, agreed = false;
  String? error, proof;
  String? selectedId;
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
      final results = await Future.wait([
        PremiumService.packages(),
        PremiumService.requests(),
      ]);
      if (mounted) {
        setState(() {
          packages = results[0];
          requests = results[1];
          selectedId ??= packages.firstOrNull?['id'] as String?;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is AppBackendException
              ? e.message
              : 'Paket premium gagal dimuat.';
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

  Future<void> _pick() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 2097152) {
        throw const AppBackendException('Ukuran bukti maksimal 2 MB.');
      }
      if (mounted) {
        setState(() {
          proof = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AppBackendException ? e.message : 'Gambar gagal dipilih.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (busy || proof == null || selectedId == null || !agreed) return;
    setState(() {
      busy = true;
    });
    try {
      await PremiumService.submit(selectedId!, proof!);
      if (mounted) {
        setState(() {
          proof = null;
          agreed = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bukti dikirim. Premium aktif setelah diperiksa admin.',
            ),
          ),
        );
        await _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AppBackendException
                  ? e.message
                  : 'Pengiriman gagal. Coba lagi.',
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

  @override
  Widget build(BuildContext context) {
    final pending = requests.any((r) => r['status'] == 'pending');
    final pack = packages.where((p) => p['id'] == selectedId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Premium Manual')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? AppErrorState(title: error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (pending)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Bukti pembayaran sedang menunggu review admin. Jangan membayar ulang.',
                        ),
                      ),
                    ),
                  if (!pending && pack != null) ...[
                    DropdownButton<String>(
                      isExpanded: true,
                      value: selectedId,
                      items: [
                        for (final p in packages)
                          DropdownMenuItem(
                            value: p['id'] as String,
                            child: Text('${p['title']} · Rp${p['amount']}'),
                          ),
                      ],
                      onChanged: busy
                          ? null
                          : (v) => setState(() {
                              selectedId = v;
                            }),
                    ),
                    Text(
                      'Bayar Rp${pack['amount']} untuk ${pack['duration_days']} hari. Simpan QRIS melalui halaman web jika membayar dari perangkat yang sama.',
                    ),
                    const SizedBox(height: 16),
                    AppCachedImage(
                      imageUrl: pack['qris_url'] as String,
                      height: 280,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: busy ? null : _pick,
                      icon: const Icon(Icons.upload),
                      label: const Text('Pilih Bukti Pembayaran'),
                    ),
                    if (proof != null)
                      Image.memory(
                        base64Decode(proof!),
                        height: 180,
                        errorBuilder: (_, error, stack) => const Text(
                          'Bukti tidak dapat ditampilkan. Pilih gambar lain.',
                        ),
                      ),
                    CheckboxListTile(
                      value: agreed,
                      onChanged: busy
                          ? null
                          : (v) => setState(() {
                              agreed = v ?? false;
                            }),
                      title: const Text(
                        'Saya sudah membayar sesuai nominal dan bukti ini milik saya.',
                      ),
                    ),
                    FilledButton(
                      onPressed: busy || proof == null || !agreed
                          ? null
                          : _submit,
                      child: Text(
                        busy ? 'Mengirim...' : 'Kirim Bukti ke Admin',
                      ),
                    ),
                  ],
                  if (packages.isEmpty) const Text('Belum ada paket tersedia.'),
                  const SizedBox(height: 24),
                  Text(
                    'Riwayat Pembayaran',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final r in requests)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Rp${r['amount']} · ${r['duration_days']} hari',
                      ),
                      subtitle: Text(
                        '${r['status']}\n${r['decision_reason'] == '' ? r['created_at'] : r['decision_reason']}',
                      ),
                    ),
                  if (requests.isEmpty) const Text('Belum ada pembayaran.'),
                ],
              ),
            ),
    );
  }
}
