import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';

/// Manajemen profil — cerminan modal #modalAkun di web:
/// ubah nama profil aktif, daftar profil tersimpan (ketuk untuk pindah),
/// buat profil baru. Ditampilkan sebagai layar penuh (adaptasi mobile).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _editNameController;
  final _newNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _editNameController = TextEditingController(
      text: context.read<AppState>().activeProfile ?? '',
    );
  }

  @override
  void dispose() {
    _editNameController.dispose();
    _newNameController.dispose();
    super.dispose();
  }

  Future<void> _saveRename() async {
    final state = context.read<AppState>();
    final newName = _editNameController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.t('name_empty'))));
      return;
    }
    if (newName == state.activeProfile) {
      Navigator.of(context).pop();
      return;
    }
    if (state.profiles.contains(newName)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.t('name_exists'))));
      return;
    }
    final ok = await state.renameActiveProfile(newName);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? state.t('name_saved') : state.t('name_exists')),
      ),
    );
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _createProfile() async {
    final state = context.read<AppState>();
    final name = _newNameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.t('name_empty'))));
      return;
    }
    if (state.profiles.contains(name)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.t('name_exists'))));
      return;
    }
    await state.createProfile(name);
    if (!mounted) return;
    _newNameController.clear();
    Navigator.of(context).pop();
  }

  /// Hapus profil (2.9.35): dialog konfirmasi menyebut nama profil +
  /// jumlah data yang ikut terhapus. Bila profil yang dihapus sedang
  /// aktif dan ada profil lain, profil aktif pindah otomatis ke profil
  /// lain itu (lihat [AppState.deleteProfile]); bila ini satu-satunya
  /// profil, hapusan ditolak dengan pesan jelas.
  Future<void> _deleteProfile(String name) async {
    final state = context.read<AppState>();
    final counts = await state.profileDataCounts(name);
    final parts = <String>[];
    if (counts.transactions > 0) {
      parts.add(
        state.t('profile_delete_n_trx', {'n': '${counts.transactions}'}),
      );
    }
    if (counts.bills > 0) {
      parts.add(state.t('profile_delete_n_bills', {'n': '${counts.bills}'}));
    }
    if (counts.debts > 0) {
      parts.add(
        state.t('profile_delete_n_debts', {'n': '${counts.debts}'}),
      );
    }
    final details = parts.isEmpty
        ? state.t('profile_delete_no_data')
        : parts.join(', ');
    final isActive = name == state.activeProfile;
    final nextActive = isActive
        ? state.profiles.firstWhere((p) => p != name, orElse: () => '')
        : '';
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.t('profile_delete_title', {'name': name})),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.t('profile_delete_warning', {
                'name': name,
                'details': details,
              }),
            ),
            if (isActive && nextActive.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                state.t('profile_delete_active_note', {'name': nextActive}),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(state.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(state.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await state.deleteProfile(name);
    if (!mounted) return;
    switch (result) {
      case DeleteProfileResult.deleted:
        // Kolom ubah-nama menampilkan profil aktif; bila yang dihapus
        // adalah profil aktif, segarkan isinya ke profil baru.
        _editNameController.text = state.activeProfile ?? '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.t('profile_delete_success', {'name': name}),
            ),
          ),
        );
      case DeleteProfileResult.onlyProfile:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.t('profile_delete_only'))),
        );
      case DeleteProfileResult.notFound:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(state.t('settings_profile')),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: softSurface(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        state.t('edit_profile_name'),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      // ID profil aktif (2.9.52) — tetap sama walau
                      // nama diganti.
                      if (state
                          .profileIdLabel(state.activeProfile)
                          .isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          state.profileIdLabel(state.activeProfile),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: mutedTextColor(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _editNameController,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: cardSurface(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveRename,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: Text(state.t('save_name_change')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              state.t('saved_profiles'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...state.profiles.map((name) {
              final isActive = name == state.activeProfile;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: softSurface(context),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () async {
                      await state.switchProfile(name);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: isActive
                            ? Border.all(color: primaryTextColor(context), width: 2)
                            : null,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                ),
                                // ID profil (2.9.52) di samping nama —
                                // membedakan profil bernama sama.
                                if (state.profileIdLabel(name).isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    state.profileIdLabel(name),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: mutedTextColor(context),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isActive)
                            const Icon(
                              Icons.check_rounded,
                              color: AppColors.green,
                              size: 18,
                            ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.red,
                              size: 20,
                            ),
                            tooltip: state.t('delete'),
                            onPressed: () => _deleteProfile(name),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            TextField(
              controller: _newNameController,
              decoration: InputDecoration(
                hintText: state.t('create_new_profile'),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _createProfile(),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _createProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: softSurface(context),
                  foregroundColor: primaryTextColor(context),
                ),
                child: Text(state.t('create_new_profile')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
