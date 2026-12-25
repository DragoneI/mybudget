import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../i18n.dart';
import '../providers.dart';
import '../theme.dart';

class ProfileAvatarButton extends ConsumerWidget {
  const ProfileAvatarButton({
    super.key,
    this.radius = 20,
    this.onTap,
  });

  final double radius;
  final VoidCallback? onTap;

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openEditor(BuildContext context, WidgetRef ref) async {
    final prefs = ref.read(prefsProvider);
    final initialName = ref.read(userNameProvider);
    final nameCtrl = TextEditingController(text: initialName);
    final messenger = ScaffoldMessenger.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.sheetColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final currentName = nameCtrl.text;
            final currentAvatar = sheetRef.watch(avatarPathProvider);
            final hasValidFile =
                currentAvatar != null && File(currentAvatar).existsSync();

            Future<void> pickPhoto() async {
              try {
                final picker = ImagePicker();
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 512,
                  maxHeight: 512,
                  imageQuality: 85,
                );
                if (picked == null) return;

                final dir = await getApplicationDocumentsDirectory();
                final oldPath = currentAvatar;
                final targetPath =
                    '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
                final savedFile = await File(picked.path).copy(targetPath);

                if (oldPath != null && oldPath != targetPath) {
                  await FileImage(File(oldPath)).evict();
                  final oldFile = File(oldPath);
                  if (oldFile.existsSync()) {
                    await oldFile.delete();
                  }
                }

                await FileImage(savedFile).evict();
                await prefs.setAvatarPath(savedFile.path);
                sheetRef.read(avatarPathProvider.notifier).state =
                    savedFile.path;
              } catch (_) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(tr(ref, 'avatar_load_error')),
                  ),
                );
              }
            }

            Future<void> removePhoto() async {
              try {
                if (currentAvatar != null) {
                  await FileImage(File(currentAvatar)).evict();
                  final f = File(currentAvatar);
                  if (f.existsSync()) {
                    await f.delete();
                  }
                }
                await prefs.setAvatarPath(null);
                sheetRef.read(avatarPathProvider.notifier).state = null;
              } catch (_) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(tr(ref, 'avatar_remove_error')),
                  ),
                );
              }
            }

            Future<void> saveName() async {
              final trimmed = nameCtrl.text.trim();
              await prefs.setUserName(trimmed);
              sheetRef.read(userNameProvider.notifier).state = trimmed;
              if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
            }

            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            final initials = _initials(currentName);

            return Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    tr(ref, 'local_profile'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.navy,
                    backgroundImage:
                        hasValidFile ? FileImage(File(currentAvatar)) : null,
                    child: hasValidFile
                        ? null
                        : initials.isNotEmpty
                            ? Text(
                                initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : const Icon(
                                Icons.person_rounded,
                                size: 42,
                                color: Colors.white,
                              ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: pickPhoto,
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(tr(ref, 'photo')),
                      ),
                      if (hasValidFile)
                        TextButton.icon(
                          onPressed: removePhoto,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: Text(tr(ref, 'delete')),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => (ctx as Element).markNeedsBuild(),
                    decoration: InputDecoration(
                      labelText: tr(ref, 'first_name_hint'),
                      filled: true,
                      fillColor: context.fieldColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.strong,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: saveName,
                      child: Text(
                        tr(ref, 'save'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userName = ref.watch(userNameProvider);
    final path = ref.watch(avatarPathProvider);
    final hasFile = path != null && File(path).existsSync();
    final initials = _initials(userName);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap ?? () => _openEditor(context, ref),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Colors.white,
        backgroundImage: hasFile ? FileImage(File(path)) : null,
        child: hasFile
            ? null
            : initials.isNotEmpty
                ? Text(
                    initials,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: radius * 0.72,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : Icon(
                    Icons.person_rounded,
                    size: radius * 1.15,
                    color: AppColors.navy,
                  ),
      ),
    );
  }
}