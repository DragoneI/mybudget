import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/shell/main_shell.dart';
import 'format.dart';
import 'i18n.dart';
import 'models.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/profile_avatar_button.dart';

/// Page type des maquettes : en-tête bleu nuit + grande feuille arrondie.
class HeaderScaffold extends StatelessWidget {
  const HeaderScaffold({
    super.key,
    this.title = '',
    this.titleWidget,
    this.leading,
    this.header = const [],
    required this.body,
    this.trailing,
  });

  final String title;
  final Widget? titleWidget;
  final Widget? leading;
  final List<Widget> header;
  final Widget body;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final avatar = trailing ??
        ProfileAvatarButton(
          radius: 18,
          onTap: () {
            final container = ProviderScope.containerOf(context, listen: false);
            container.read(shellTabIndexProvider.notifier).state = 4;
          },
        );
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: titleWidget != null
                  ? Row(children: [Expanded(child: titleWidget!), avatar])
                  : Row(children: [
                      SizedBox(width: 40, child: leading),
                      Expanded(
                        child: Center(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      avatar,
                    ]),
            ),
            ...header,
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.sheetColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SummaryHeader extends StatelessWidget {
  const SummaryHeader({
    super.key,
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    this.progress,
    this.progressRight,
    this.message,
  });

  final String leftLabel, leftValue, rightLabel, rightValue;
  final double? progress;
  final String? progressRight;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _Stat(leftLabel, leftValue, Colors.white)),
                Container(
                  width: 1,
                  color: Colors.white24,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                ),
                Expanded(child: _Stat(rightLabel, rightValue, const Color(0xFF60A5FA))),
              ],
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            _ProgressPill(progress: progress!, right: progressRight ?? ''),
          ],
          if (message != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.info_outline_rounded, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  message!,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.progress, required this.right});
  final double progress;
  final String right;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.navy, fontSize: 11, fontWeight: FontWeight.w600);
    return Container(
      height: 22,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0).toDouble(),
                heightFactor: 1,
                child: Container(color: const Color(0xFFCBD5E1)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${(progress * 100).round()}%', style: style),
                Text(right, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });
  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.isDark ? AppColors.navy : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: items.entries.map((e) {
          final sel = e.key == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? context.strong : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : context.muted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, this.size = 44});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Icon(icon, color: color, size: size * .5),
    );
  }
}

class TxTile extends ConsumerWidget {
  const TxTile({
    super.key,
    required this.tx,
    required this.cur,
    this.onTap,
  });
  final Tx tx;
  final String cur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider);
    final appLocale = ref.watch(localeProvider);
    final c = catByIdFrom(cats, tx.categoryId);
    final catLabel = c.localizedName(appLocale);
    final isExp = tx.type == TxType.expense;

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          IconTile(icon: c.icon, color: c.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.note.isEmpty ? catLabel : tx.note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(catLabel, style: TextStyle(color: context.muted, fontSize: 12)),
              ],
            ),
          ),
          Text(
            money(isExp ? -tx.amount : tx.amount, cur, signed: true),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isExp ? context.accent : AppColors.income,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: row,
    );
  }
}
