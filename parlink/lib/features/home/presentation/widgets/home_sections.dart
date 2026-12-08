import 'package:flutter/material.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';

class HomeFeaturedSlider extends StatefulWidget {
  const HomeFeaturedSlider({
    required this.items,
    this.onItemTap,
    super.key,
  });

  final List<HomeHeroItem> items;
  final ValueChanged<HomeHeroItem>? onItemTap;

  @override
  State<HomeFeaturedSlider> createState() => _HomeFeaturedSliderState();
}

class _HomeFeaturedSliderState extends State<HomeFeaturedSlider> {
  late final PageController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 188,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.items.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (context, i) {
              final item = widget.items[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _HeroCard(
                  item: item,
                  onTap: widget.onItemTap == null
                      ? null
                      : () => widget.onItemTap!(item),
                ),
              );
            },
          ),
        ),
        if (widget.items.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.items.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _index == i ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _index == i
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class QuickAccessSection extends StatelessWidget {
  const QuickAccessSection({
    required this.items,
    required this.onItemTap,
    this.districtLabel = 'حوزه من',
    this.sectionTitle = 'امکانات پارلینک',
    super.key,
  });

  final List<QuickAccessItem> items;
  final ValueChanged<QuickAccessItem> onItemTap;
  final String districtLabel;
  final String sectionTitle;

  @override
  Widget build(BuildContext context) {
    final shown = items.take(9).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  sectionTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FeatureImage(
                      asset: ParlinkGlyphs.location,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      districtLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 3;
              const spacing = 10.0;
              final cardWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: shown
                    .map(
                      (item) => SizedBox(
                        width: cardWidth,
                        child: _QuickAccessTile(
                          item: item,
                          onTap: () => onItemTap(item),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ParlinkBottomNavigation extends StatelessWidget {
  const ParlinkBottomNavigation({
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// ترتیب با خانه در اولین جایگاه از سمت راست — هم‌تراز IndexedStack شِل.
  static const _items =
      <({String asset, String label, bool center, String identifier})>[
    (
      asset: ParlinkGlyphs.home,
      label: 'خانه',
      center: true,
      identifier: SemanticsIds.shellNavHome,
    ),
    (
      asset: ParlinkGlyphs.people,
      label: 'نماینده‌ها',
      center: false,
      identifier: SemanticsIds.shellNavRepresentatives,
    ),
    (
      asset: ParlinkGlyphs.support,
      label: 'حمایتی',
      center: false,
      identifier: SemanticsIds.shellNavSupport,
    ),
    (
      asset: ParlinkGlyphs.account,
      label: 'حساب من',
      center: false,
      identifier: SemanticsIds.shellNavProfile,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _NavItem(
                  asset: _items[i].asset,
                  label: _items[i].label,
                  selected: currentIndex == i,
                  emphasize: _items[i].center,
                  identifier: _items[i].identifier,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.asset,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emphasize = false,
    this.identifier,
  });

  final String asset;
  final String label;
  final bool selected;
  final bool emphasize;
  final VoidCallback onTap;
  final String? identifier;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;

    final Widget itemContent;
    if (emphasize) {
      itemContent = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryLight,
                              AppColors.primary,
                              AppColors.primaryDark,
                            ],
                          )
                        : null,
                    color: selected
                        ? null
                        : Colors.white.withValues(alpha: 0.55),
                    border: Border.all(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.45)
                          : AppColors.glassBorder,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: selected ? 0.35 : 0.12,
                        ),
                        blurRadius: selected ? 14 : 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: FeatureImage(
                    asset: asset,
                    size: 26,
                    opacity: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      itemContent = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFDCF5ED) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FeatureImage(
                  asset: asset,
                  size: 24,
                  opacity: selected ? 1 : 0.55,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: selected
                            ? const Color(0xFF055B53)
                            : AppColors.textMuted,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 10.5,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      identifier: identifier,
      label: label,
      button: true,
      selected: selected,
      child: itemContent,
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.item, this.onTap});

  final HomeHeroItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLocal = (item.imageAsset ?? '').isNotEmpty;
    final hasNetwork = (item.imageUrl ?? '').isNotEmpty;

    return Semantics(
      identifier: SemanticsIds.homeFeaturedSlider,
      label: item.title,
      button: true,
      child: Material(
        color: AppColors.surface,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
            if (hasNetwork)
              AppCachedNetworkImage(
                imageUrl: item.imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.center,
                errorBuilder: (_, _, _) => hasLocal
                    ? Image.asset(
                        item.imageAsset!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: Alignment.center,
                        filterQuality: FilterQuality.medium,
                      )
                    : _HeroFallback(accent: item.accent),
              )
            else if (hasLocal)
              Image.asset(
                item.imageAsset!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.center,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stack) {
                  return _HeroFallback(accent: item.accent);
                },
              )
            else
              _HeroFallback(accent: item.accent),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0x11000000),
                    Color(0xCC0B2E2A),
                    Color(0xEE06201C),
                  ],
                  stops: [0, 0.35, 0.72, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      height: 1.35,
                      shadows: const [
                        Shadow(color: Color(0x66000000), blurRadius: 8),
                      ],
                    ),
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (item.cta.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        item.cta,
                        style: textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            accent.withValues(alpha: 0.85),
            AppColors.primaryDark,
          ],
        ),
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({required this.item, required this.onTap});

  final QuickAccessItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      identifier: SemanticsIds.homeQuickAccess(item.id),
      label: item.title,
      button: true,
      child: Material(
        color: AppColors.surface,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        child: InkWell(
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FeatureImage(
                    asset: ParlinkGlyphs.forQuickAccessId(item.id) ??
                        ParlinkGlyphs.forIcon(item.icon) ??
                        ParlinkGlyphs.home,
                    size: 58,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
