/// Presentational building blocks for the home feed.
///
/// Stateless, callback-driven, and free of routing / services, so every
/// piece can be widget-tested without the router (this file must never
/// import routes/app_router.dart).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/campaign.dart';
import '../../widgets/ui.dart';
import '../../widgets/appearance_settings.dart';
import 'feed_logic.dart';

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

/// One top row — wordmark, balance pill, appearance button — then the video
/// and survey title. (No time-of-day greeting: owner, 2026-10-21.)
class FeedHeader extends StatelessWidget {
  const FeedHeader({
    super.key,
    required this.balance,
    required this.onBalanceTap,
    this.guest = false,
  });

  /// Null while the profile is loading (the pill shows a placeholder).
  final double? balance;
  final VoidCallback onBalanceTap;

  /// A not-signed-in visitor: the balance pill becomes a 'Нэвтрэх' pill
  /// ([onBalanceTap] then opens sign-in).
  final bool guest;

  static const String title = 'Видео & судалгаа';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const UziyWordmark(),
            const SizedBox(width: AppSpacing.md),
            // The pill takes whatever the wordmark and the button leave; a
            // huge balance scales down inside it instead of pushing the row
            // off screen.
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: guest
                    ? GuestSignInPill(onTap: onBalanceTap)
                    : BalancePill(balance: balance, onTap: onBalanceTap),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const ThemeModeButton(),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          header: true,
          child: Text(title, style: context.textStyles.pageTitle),
        ),
      ],
    );
  }
}

/// Header pill for a guest: a gold 'Нэвтрэх' call to action.
class GuestSignInPill extends StatelessWidget {
  const GuestSignInPill({super.key, required this.onTap});

  final VoidCallback onTap;

  static const String label = 'Нэвтрэх';

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      haptic: true,
      scale: 0.95,
      semanticLabel: label,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppLayout.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: context.colors.surfaceElevated,
          borderRadius: AppRadii.brPill,
          border:
              Border.all(color: context.colors.primary.withValues(alpha: 0.28)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style:
              context.textStyles.label.copyWith(color: context.colors.primary),
        ),
      ),
    );
  }
}

/// Wallet shortcut in the header: coin + counting balance + chevron.
class BalancePill extends StatelessWidget {
  const BalancePill({super.key, required this.balance, required this.onTap});

  /// Null shows a static placeholder bar instead of a number.
  final double? balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = balance;
    return Pressable(
      onTap: onTap,
      haptic: true,
      scale: 0.95,
      semanticLabel:
          b == null ? 'Хэтэвч' : 'Хэтэвч, үлдэгдэл ${formatTugrik(b)}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppLayout.minTapTarget),
        padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
        decoration: BoxDecoration(
          color: context.colors.surfaceElevated,
          borderRadius: AppRadii.brPill,
          border:
              Border.all(color: context.colors.primary.withValues(alpha: 0.28)),
          boxShadow: AppShadows.glow(
            context.colors.primary,
            strength: 0.25,
            blur: 18,
            offset: const Offset(0, 4),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final Widget amount = AnimatedSwitcher(
              duration: AppMotion.duration(context, AppDurations.normal),
              child: b == null
                  ? Container(
                      key: const ValueKey('balance-placeholder'),
                      width: 52,
                      height: 14,
                      decoration: BoxDecoration(
                        // One step above the pill's surfaceElevated fill.
                        color: context.colors.surfaceHighlight,
                        borderRadius: AppRadii.brXs,
                      ),
                    )
                  : AnimatedMoney(
                      key: const ValueKey('balance-value'),
                      value: b,
                      memoryKey: MoneyMemory.balance,
                      style: context.textStyles.money.copyWith(fontSize: 15),
                    ),
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinIcon(size: 26),
                const SizedBox(width: AppSpacing.sm),
                // With a width cap (the header) the amount scales down to
                // fit; with no cap it simply hugs its text.
                if (box.hasBoundedWidth)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: amount,
                    ),
                  )
                else
                  amount,
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.colors.textSecondary,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Earning-potential hero
// ---------------------------------------------------------------------------

/// Compact earnings overview with a counted-up total and
/// '2 видео · 1 судалгаа' underneath and a decorative coin stack.
class EarningsHeroCard extends StatelessWidget {
  const EarningsHeroCard({super.key, required this.summary});

  final FeedSummary summary;

  static const String label = 'Боломжит урамшуулал';

  /// Width the decorative coin stack takes, including its gap.
  static const double _coinsReserve = 78 + AppSpacing.md;

  /// Text column width (at 1.0x text) the coin stack must leave free; scaled
  /// by the OS text size. A 320pt phone keeps the coins at 1.0x and drops
  /// them at 1.3x.
  static const double minTextColumn = 150;

  /// Whether a card [width] wide has room for the coin stack at
  /// [textScale].
  static bool showsCoins(double width, double textScale) =>
      width - _padding.horizontal - _coinsReserve >= minTextColumn * textScale;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 18, 16, 20);

  /// Fill and inks of the card: a flat forest sheet with white ink, the same
  /// in light and dark (owner, 2026-12-26). No gradient.
  static ({Color fill, Color ink, Color caption}) lookIn(AppPalette c) => (
        fill: c.brandSheet,
        ink: c.onActionFill,
        caption: c.onActionFill.withValues(alpha: 0.8),
      );

  @override
  Widget build(BuildContext context) {
    final caption = summaryCaption(summary);
    final look = lookIn(context.colors);
    final moneyStyle =
        context.textStyles.moneyLarge.copyWith(color: look.ink, fontSize: 32);

    return MergeSemantics(
      child: AppCard(
        padding: EdgeInsets.zero,
        color: look.fill,
        radius: AppRadii.xl,
        borderColor: Colors.transparent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showCoins = showsCoins(
              constraints.maxWidth,
              MediaQuery.textScalerOf(context).scale(16) / 16,
            );
            return Padding(
              padding: _padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: context.textStyles.label
                                    .copyWith(color: look.ink)),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: summary.onlyVouchers
                                  ? Text(voucherCountLabel(summary),
                                      style: moneyStyle)
                                  : AnimatedMoney(
                                      value: summary.totalReward,
                                      style: moneyStyle,
                                    ),
                            ),
                            if (caption.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(caption,
                                  style: context.textStyles.caption
                                      .copyWith(color: look.caption)),
                            ],
                          ],
                        ),
                      ),
                      if (showCoins) ...[
                        const SizedBox(width: AppSpacing.md),
                        const _CoinStack(),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CoinStack extends StatelessWidget {
  const _CoinStack();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(
        width: 78,
        height: 72,
        child: Stack(
          children: [
            Positioned(right: 0, top: 0, child: CoinIcon(size: 54)),
            Positioned(left: 0, bottom: 0, child: CoinIcon(size: 36)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Filter
// ---------------------------------------------------------------------------

/// 'Бүгд / Видео / Судалгаа' as three separate chips, each with its icon and
/// its name, so the choice reads at a glance (owner, 2026-10-21: the old box
/// of three small words was hard to read). The counts live in the hero card
/// right above ('2 видео · 1 судалгаа'), so the chips do not repeat them.
/// The selected chip is a flat action-colour fill; changing the selection
/// plays a selection haptic. Each chip is a 44pt target.
class FeedFilterBar extends StatelessWidget {
  const FeedFilterBar({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final FeedFilter value;
  final ValueChanged<FeedFilter> onChanged;

  static const double height = 44;

  static IconData iconFor(FeedFilter f) => switch (f) {
        FeedFilter.all => AppIcons.feedAll,
        FeedFilter.video => AppIcons.feedVideo,
        FeedFilter.survey => AppIcons.feedSurvey,
      };

  @override
  Widget build(BuildContext context) {
    // Each chip takes its own width, so every label keeps the same size; a
    // narrow screen or large text scrolls the row sideways instead of
    // shrinking one chip's words.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, f) in FeedFilter.values.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            FeedFilterChip(
              icon: iconFor(f),
              label: feedFilterLabel(f),
              selected: f == value,
              onTap: () {
                if (f == value) return;
                HapticFeedback.selectionClick();
                onChanged(f);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// One chip of [FeedFilterBar].
class FeedFilterChip extends StatelessWidget {
  const FeedFilterChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = selected ? c.onActionFill : c.textSecondary;
    final duration = AppMotion.duration(context, AppDurations.fast);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.standard,
          height: FeedFilterBar.height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: selected ? c.actionFill : c.surface,
            borderRadius: AppRadii.brPill,
            border: Border.all(
              color: selected ? c.actionFill : c.borderStrong,
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: ink),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                style: context.textStyles.label.copyWith(
                  color: selected ? c.onActionFill : c.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Campaign card
// ---------------------------------------------------------------------------

/// Artwork, then the publisher with the reward beside it, then the headline.
/// The entire card is one accessible button (no separate action button).
///
/// Normally as tall as its content, with 16:9 artwork. With [fillHeight] it
/// takes the height it is given and the artwork absorbs the difference, so
/// the cards of the Home stack can all be the same size
/// ([stackHeightFor]); there the tagline and the voucher keep to one line.
class CampaignCard extends StatelessWidget {
  const CampaignCard({
    super.key,
    required this.campaign,
    required this.onTap,
    this.fillHeight = false,
  });

  final Campaign campaign;
  final VoidCallback onTap;
  final bool fillHeight;

  static const double radius = 20;
  static const double _artRatio = 16 / 9;
  static const double _padding = 16;
  static const double _titleGap = 12;
  static const int _maxLines = 2;

  /// Most lines of the tagline / voucher on a [fillHeight] card.
  static const int _maxLinesInStack = 1;

  /// One height that fits every one of [campaigns] on a card [width] wide:
  /// 16:9 artwork over the tallest text block among them.
  static double stackHeightFor(
      BuildContext context, List<Campaign> campaigns, double width) {
    final textWidth = width - 2 * _padding;
    final tallest = campaigns.fold<double>(
        0, (h, c) => math.max(h, _textHeight(context, c, textWidth)));
    return width / _artRatio + tallest + 2 * _padding;
  }

  static double _textHeight(BuildContext context, Campaign c, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    double lines(String text, TextStyle style, int maxLines, double width) {
      final painter = TextPainter(
        text: TextSpan(
            text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: maxLines,
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final title = splitCampaignTitle(c.title);
    final stacked = stacksReward(width, scaler.scale(14) / 14) &&
        c.companyName.trim().isNotEmpty;
    final publisher = math.max(_CompanyAvatar.size,
        lines(c.companyName, context.textStyles.caption, 1, width));
    var height = stacked
        ? publisher + AppSpacing.sm + RewardChip.mediumHeight
        : math.max(publisher, RewardChip.mediumHeight);
    height += _titleGap +
        lines(title.headline, CardTitle.headlineStyle, _maxLines, width);
    if (title.tagline case final tagline?) {
      height += AppSpacing.xs +
          lines(tagline, CardTitle.taglineStyle, _maxLinesInStack, width);
    }
    if (c.voucherTitle case final voucher?) {
      height += AppSpacing.sm +
          math.max(
              _VoucherLine.iconSize,
              lines(voucher, context.textStyles.label, _maxLinesInStack,
                  width - _VoucherLine.iconSize - AppSpacing.sm));
    }
    return height;
  }

  /// Narrowest text column (at 1.0x text) that keeps the publisher and the
  /// reward on one line.
  static const double minInlineWidth = 260;

  /// Text scale above which the reward moves under the publisher.
  static const double maxInlineTextScale = 1.5;

  /// Whether the reward goes on its own line under the publisher.
  static bool stacksReward(double width, double textScale) =>
      width < minInlineWidth * textScale.clamp(1.0, 2.0) ||
      textScale > maxInlineTextScale;

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    final company = c.companyName.trim();
    final minorLines = fillHeight ? _maxLinesInStack : _maxLines;
    final art = ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(radius)),
      child: _CardArt(campaign: c),
    );
    return Pressable(
      onTap: onTap,
      scale: 0.985,
      haptic: true,
      semanticLabel: campaignSemanticLabel(c),
      excludeSemantics: true,
      child: AppCard(
        padding: EdgeInsets.zero,
        radius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (fillHeight)
              Expanded(child: art)
            else
              AspectRatio(aspectRatio: _artRatio, child: art),
            Padding(
              padding: const EdgeInsets.all(_padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Who pays and what they pay share one line (the reward
                  // drops under the name when the line is too tight). The
                  // whole card is the button, so it carries no action button
                  // of its own (owner, 2026-10-21).
                  LayoutBuilder(builder: (context, constraints) {
                    final publisher = Row(children: [
                      if (company.isNotEmpty) ...[
                        _CompanyAvatar(campaignId: c.id, companyName: company),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          company,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.caption.copyWith(
                            color: context.colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ]);
                    final reward = RewardChip(reward: c.reward);
                    if (stacksReward(constraints.maxWidth,
                        MediaQuery.textScalerOf(context).scale(14) / 14)) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (company.isNotEmpty) ...[
                            publisher,
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          reward,
                        ],
                      );
                    }
                    return Row(children: [
                      Expanded(child: publisher),
                      const SizedBox(width: AppSpacing.sm),
                      reward,
                    ]);
                  }),
                  const SizedBox(height: _titleGap),
                  CardTitle(title: c.title, taglineLines: minorLines),
                  if (c.voucherTitle case final voucher?) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _VoucherLine(title: voucher, maxLines: minorLines),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the campaign's voucher gives, under the title: a ticket glyph and
/// '1 кофе үнэгүй' (the chip above only says that there is one).
class _VoucherLine extends StatelessWidget {
  const _VoucherLine({required this.title, required this.maxLines});

  final String title;
  final int maxLines;

  static const double iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(AppIcons.voucher, size: iconSize, color: ink),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.label.copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

/// Card title: the headline big and bold, the tagline underneath in a
/// lighter, smaller weight. A title without a separator is just the headline.
class CardTitle extends StatelessWidget {
  const CardTitle({super.key, required this.title, this.taglineLines = 2});

  final String title;
  final int taglineLines;

  static const TextStyle headlineStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle taglineStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    final parts = splitCampaignTitle(title);
    final tagline = parts.tagline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          parts.headline,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: headlineStyle.copyWith(color: context.colors.textPrimary),
        ),
        if (tagline != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            tagline,
            maxLines: taglineLines,
            overflow: TextOverflow.ellipsis,
            style: taglineStyle.copyWith(color: context.colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _CardArt extends StatelessWidget {
  const _CardArt({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    return Stack(
      fit: StackFit.expand,
      children: [
        CampaignArt(
          campaignId: c.id,
          companyName: c.companyName,
          thumbnailUrl: c.thumbnailUrl,
          hasVideo: c.hasVideo,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(gradient: AppGradients.scrimBottom),
        ),
        Positioned(
          left: 14,
          bottom: 14,
          child: _Medallion(hasVideo: c.hasVideo),
        ),
        Positioned(
          right: 12,
          bottom: 16,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: RewardChip.maxTextScale,
            child: TagChip(
              label: campaignKindLabel(c),
              icon:
                  c.hasVideo ? Icons.schedule_rounded : Icons.checklist_rounded,
              tone: TagTone.glass,
            ),
          ),
        ),
      ],
    );
  }
}

/// Glass play button (video) or checklist badge (survey-only) in the middle
/// of the art. Decorative: the card itself is the button.
class _Medallion extends StatelessWidget {
  const _Medallion({required this.hasVideo});

  final bool hasVideo;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.08),
        ),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.38),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.30),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: hasVideo
              ? const Padding(
                  // Optical centering: the triangle's mass sits left.
                  padding: EdgeInsets.only(left: 3),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 28,
                    color: Colors.white,
                  ),
                )
              : const Icon(
                  Icons.checklist_rounded,
                  size: 28,
                  color: Colors.white,
                ),
        ),
      ),
    );
  }
}

class _CompanyAvatar extends StatelessWidget {
  const _CompanyAvatar({required this.campaignId, required this.companyName});

  final int campaignId;
  final String companyName;

  static const double size = 24;

  @override
  Widget build(BuildContext context) {
    final palette = campaignPalette(campaignId);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette[0], palette[1]],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        alignment: Alignment.center,
        child: Text(
          monogramOf(companyName),
          maxLines: 1,
          // Fixed-size badge: size from the circle, not the OS text setting.
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            fontSize: 11,
            height: 1.0,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading skeletons
// ---------------------------------------------------------------------------

/// Loading placeholder follows the artwork, publisher and reward hierarchy.
class CampaignCardSkeleton extends StatelessWidget {
  const CampaignCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(color: context.colors.surfaceElevated),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Skeleton(width: 24, height: 24, radius: 12),
                  SizedBox(width: 8),
                  Skeleton(width: 88, height: 12),
                ]),
                SizedBox(height: 12),
                Skeleton(height: 22),
                SizedBox(height: 8),
                Skeleton(width: 160, height: 16),
                SizedBox(height: 32),
                Row(children: [
                  Expanded(child: Skeleton(height: 44, radius: 12)),
                  SizedBox(width: 32),
                  Skeleton(width: 82, height: 44, radius: 12),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading layout for the feed body: hero, filter bar and [cardCount]
/// cards, all under one shimmer.
class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({super.key, this.cardCount = 2});

  final int cardCount;

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Skeleton(height: 132, radius: AppRadii.lg),
          const SizedBox(height: AppSpacing.xl),
          const Skeleton(height: FeedFilterBar.height, radius: AppRadii.pill),
          for (var i = 0; i < cardCount; i++) ...[
            const SizedBox(height: AppSpacing.lg),
            const CampaignCardSkeleton(),
          ],
        ],
      ),
    );
  }
}
