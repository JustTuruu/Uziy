import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/campaign.dart';
import '../../models/user.dart';
import '../../routes/app_router.dart';
import '../../routes/auth_gate.dart';
import '../../services/auth_service.dart';
import '../../services/auto_refresher.dart';
import '../../services/campaign_events.dart';
import '../../services/push/push_runtime.dart';
import '../../services/viewer_service.dart';
import '../../widgets/ui.dart';
import 'feed_logic.dart';
import 'feed_widgets.dart';
import 'guest_gate_sheet.dart';

/// Home tab: wordmark + balance, earning-potential hero, kind filter and the
/// targeted campaign feed.
///
/// Stays current without pull-to-refresh: a campaign the viewer finishes
/// (see [CampaignEvents]) leaves the feed at once and the balance reloads;
/// coming back to the app reloads too. Home stays alive under the video and
/// survey screens, so without this the finished card would linger.
///
/// The cards pile up while scrolling ([SliverCardStack], owner 2026-12-29):
/// the next card settles over the previous one, whose top edge stays in
/// sight, and the filter stays pinned above them. A plain list takes over
/// when the pile would not help; see [_stacksCards].
///
/// Tab-screen layout contract: this is a body inside the shell's Scaffold
/// (which uses `extendBody: true` and a floating nav bar), so it uses
/// `SafeArea(bottom: false)` and ends its scroll content with
/// [AppLayout.scrollBottomPadding].
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  List<Campaign>? _feed;
  AppUser? _me;
  String? _error;

  /// Not signed in: a few sample cards, and tapping one asks to sign in.
  /// Fixed for this screen's life (signing in leaves it for a fresh one).
  final bool _guest = !AuthService.instance.isSignedIn;
  FeedFilter _filter = FeedFilter.all;

  final CardStackAnchor _stack = CardStackAnchor();

  /// Space between the filter and the first card: the covered cards' edges
  /// show in it, a little below the chips.
  static const double _stackTopGap = CardStackRules.edgeRoom + AppSpacing.sm;
  static const double _cardGap = AppSpacing.lg;

  /// True while a button-triggered reload (retry / 'Шинэчлэх') is running.
  bool _reloading = false;

  late final AutoRefresher _refresher = AutoRefresher(onRefresh: _load);
  StreamSubscription<CampaignCompleted>? _completions;

  /// Finished here; kept out of every later load, so a reply that was
  /// already on its way cannot bring the card back.
  final Set<int> _finished = {};

  @override
  void initState() {
    super.initState();
    _refresher.refresh();
    _completions = CampaignEvents.instance.completed.listen(_onCompleted);
    // Logged in and on Home: the right moment for the notification prompt.
    if (!_guest) PushRuntime.instance.onHomeReached();
  }

  @override
  void dispose() {
    _completions?.cancel();
    _refresher.dispose();
    super.dispose();
  }

  /// Drop the finished card now; then reload quietly for the new balance
  /// (and anything else that changed on the server).
  void _onCompleted(CampaignCompleted event) {
    final feed = _feed;
    if (!mounted) return;
    _finished.add(event.campaignId);
    if (feed != null) {
      setState(() => _feed = withoutCampaign(feed, event.campaignId));
    }
    _refresher.refresh();
  }

  Future<void> _load() async {
    if (_guest) return _loadGuest();
    try {
      final results = await Future.wait([
        ViewerService.instance.feed(),
        ViewerService.instance.me(),
      ]);
      if (!mounted) return;
      setState(() {
        _feed = _finished.fold<List<Campaign>>(
          results[0] as List<Campaign>,
          withoutCampaign,
        );
        _me = results[1] as AppUser;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401 || e.statusCode == 403) {
        await AuthService.instance.logout();
        if (!mounted) return;
        context.go(Routes.login);
        return;
      }
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Сервертэй холбогдож чадсангүй');
    }
  }

  Future<void> _loadGuest() async {
    try {
      final feed = await ViewerService.instance.guestFeed();
      if (!mounted) return;
      setState(() {
        _feed = feed;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Сервертэй холбогдож чадсангүй');
    }
  }

  /// Button-driven reload. [clearError] hides the banner while retrying, so
  /// a feed that never loaded shows skeletons again instead of a stale
  /// error. The fetch itself is always [_load].
  Future<void> _reload({bool clearError = false}) async {
    if (_reloading) return;
    setState(() {
      _reloading = true;
      if (clearError) _error = null;
    });
    try {
      await _refresher.refresh();
    } finally {
      if (mounted) setState(() => _reloading = false);
    }
  }

  void _openCampaign(Campaign c) {
    if (_guest) {
      _askToSignIn(next: campaignRoute(c));
      return;
    }
    // Survey-only campaigns skip the video player.
    context.push(campaignRoute(c), extra: c);
  }

  /// Guest tapped a campaign: offer register / login and bring them back to
  /// [next] once they are in.
  Future<void> _askToSignIn({required String next}) async {
    final choice = await showGuestGateSheet(context);
    if (choice == null || !mounted) return;
    final route = switch (choice) {
      GuestChoice.register => Routes.register,
      GuestChoice.login => Routes.login,
    };
    context.push(authLocation(route, next: next));
  }

  /// [context] is inside the feed's scroll view. A new filter is a new
  /// pile, so it starts from its first card.
  void _onFilterChanged(BuildContext context, FeedFilter f) {
    final position = Scrollable.of(context).position;
    if (_stack.count > 0 && position.pixels > _stack.start) {
      position.jumpTo(_stack.start);
    }
    setState(() => _filter = f);
  }

  /// Opens the top card; a tap on the visible edge of a covered one brings
  /// that card back instead.
  void _onStackedCardTap(BuildContext context, int index, Campaign c) {
    final position = Scrollable.of(context).position;
    if (!_stack.isCovered(index, position.pixels)) return _openCampaign(c);
    position.animateTo(
      _stack.offsetOf(index),
      duration: AppDurations.medium,
      curve: AppMotion.standard,
    );
  }

  /// Whether the cards pile up. Not for a single card, not for viewers who
  /// asked for less motion or use a screen reader, and not where a whole
  /// card has no room under the filter (landscape, very large text).
  static bool _stacksCards(BuildContext context,
          {required int cards,
          required double tail,
          required double bottomPad}) =>
      cards > 1 &&
      !AppMotion.reduced(context) &&
      !MediaQuery.accessibleNavigationOf(context) &&
      tail >= bottomPad;

  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    final error = _error;
    final summary = feed == null ? null : summarizeFeed(feed);
    final showFilter = summary != null && shouldShowFilter(summary);
    final filter =
        summary == null ? FeedFilter.all : effectiveFilter(_filter, summary);
    final visible = feed == null ? <Campaign>[] : filterFeed(feed, filter);
    final bottomPad = AppLayout.scrollBottomPadding(context);

    return AmbientBackground(
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Phone: 20pt gutters. Tablet / landscape: center a 560pt column.
            final gutter = math.max(
              AppLayout.screenPadding,
              (constraints.maxWidth - AppLayout.maxContentWidth) / 2,
            );
            EdgeInsets pad({double top = 0}) =>
                EdgeInsets.fromLTRB(gutter, top, gutter, 0);

            final pinned = _stackTopGap +
                (showFilter ? AppSpacing.md + FeedFilterBar.height : 0);
            final itemExtent = visible.isEmpty
                ? 0.0
                : _cardGap +
                    CampaignCard.stackHeightFor(
                        context, visible, constraints.maxWidth - 2 * gutter);
            final tail = CardStackRules.tailExtent(
              viewport: constraints.maxHeight,
              pinned: pinned,
              itemExtent: itemExtent,
            );
            final stacked = _stacksCards(context,
                cards: visible.length, tail: tail, bottomPad: bottomPad);
            if (!stacked) _stack.clear();

            return RefreshIndicator(
              onRefresh: _refresher.refresh,
              color: context.colors.primary,
              backgroundColor: context.colors.surfaceElevated,
              child: CustomScrollView(
                physics: CardStackPhysics(
                  anchor: _stack,
                  parent: const AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    key: const ValueKey('feed-header'),
                    padding: pad(top: AppSpacing.md),
                    sliver: SliverToBoxAdapter(
                      child: FeedHeader(
                        balance: _me?.balance,
                        guest: _guest,
                        // The guest pill is plain 'Нэвтрэх': straight to login.
                        onBalanceTap: _guest
                            ? () => context.push(Routes.login)
                            : () => context.go(Routes.wallet),
                      ),
                    ),
                  ),
                  if (error != null)
                    SliverPadding(
                      key: const ValueKey('feed-error'),
                      padding: pad(top: AppSpacing.xl),
                      sliver: SliverToBoxAdapter(
                        child: StatusBanner(
                          message: error,
                          actionLabel: 'Дахин оролдох',
                          onAction: () => _reload(clearError: true),
                        ),
                      ),
                    ),

                  // Loading: skeletons shaped like the real content.
                  if (feed == null && error == null)
                    SliverPadding(
                      key: const ValueKey('feed-loading'),
                      padding: pad(top: AppSpacing.xl),
                      sliver: const SliverToBoxAdapter(child: FeedSkeleton()),
                    ),

                  // Never loaded and failed: a calm illustration under the
                  // banner (the banner carries the retry).
                  if (feed == null && error != null)
                    SliverFillRemaining(
                      key: const ValueKey('feed-failed'),
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: bottomPad),
                        child: Center(
                          child: EmptyState(
                            icon: Icons.cloud_off_rounded,
                            iconColor: context.colors.accent,
                            title: 'Одоогоор ачаалж чадсангүй',
                            message: 'Түр хүлээгээд дахин оролдоно уу.',
                          ),
                        ),
                      ),
                    ),

                  if (feed != null && feed.isEmpty)
                    SliverFillRemaining(
                      key: const ValueKey('feed-empty'),
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: bottomPad),
                        child: Center(
                          child: EmptyState(
                            icon: Icons.video_library_outlined,
                            title: 'Одоогоор судалгаа алга байна',
                            message: 'Дараа дахин шалгаарай. Шинэ видео, '
                                'судалгаа нэмэгдэхэд энд харагдана.',
                            action: AppButton(
                              label: 'Шинэчлэх',
                              icon: Icons.refresh_rounded,
                              variant: AppButtonVariant.secondary,
                              expand: false,
                              loading: _reloading,
                              onPressed: _reload,
                            ),
                          ),
                        ),
                      ),
                    ),

                  if (feed != null && feed.isNotEmpty) ...[
                    SliverPadding(
                      key: const ValueKey('feed-hero'),
                      padding: pad(top: AppSpacing.xl),
                      sliver: SliverToBoxAdapter(
                        child: FadeSlideIn(
                          child: EarningsHeroCard(summary: summary!),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: pad(top: AppSpacing.xl),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: [
                            Expanded(
                                child: Text('Шинээр нэмэгдсэн',
                                    style: context.textStyles.title)),
                            Text('${visible.length}',
                                style: context.textStyles.caption),
                          ],
                        ),
                      ),
                    ),
                    if (stacked)
                      ..._stackSlivers(
                        context,
                        visible: visible,
                        filter: filter,
                        showFilter: showFilter,
                        gutter: gutter,
                        pinned: pinned,
                        itemExtent: itemExtent,
                      )
                    else
                      ..._listSlivers(
                        visible: visible,
                        filter: filter,
                        showFilter: showFilter,
                        pad: pad,
                      ),
                  ],

                  if (feed != null ? feed.isNotEmpty : error == null)
                    SliverToBoxAdapter(
                      key: const ValueKey('feed-bottom'),
                      child: stacked
                          ? _StackTail(height: tail, bottomPad: bottomPad)
                          : SizedBox(height: bottomPad),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _filterBar(FeedFilter filter) => FadeSlideIn(
        index: 1,
        child: Builder(
          builder: (context) => FeedFilterBar(
            value: filter,
            onChanged: (f) => _onFilterChanged(context, f),
          ),
        ),
      );

  /// The pinned filter (or just its spacing) and the pile under it. The
  /// header needs no fill: nothing but the covered edges passes behind it.
  List<Widget> _stackSlivers(
    BuildContext context, {
    required List<Campaign> visible,
    required FeedFilter filter,
    required bool showFilter,
    required double gutter,
    required double pinned,
    required double itemExtent,
  }) {
    final colors = context.colors;
    return [
      PinnedHeaderSliver(
        key: const ValueKey('feed-filter-pinned'),
        child: SizedBox(
          height: pinned,
          child: showFilter
              ? Padding(
                  padding: EdgeInsets.fromLTRB(
                      gutter, AppSpacing.md, gutter, _stackTopGap),
                  child: _filterBar(filter),
                )
              : null,
        ),
      ),
      SliverPadding(
        key: const ValueKey('feed-stack'),
        padding: EdgeInsets.symmetric(horizontal: gutter),
        // Keyed by filter: switching tabs remounts the pile so the cards
        // cascade in again.
        sliver: SliverCardStack(
          key: ValueKey('feed-stack-${filter.name}'),
          anchor: _stack,
          itemExtent: itemExtent,
          gap: _cardGap,
          pinnedExtent: pinned,
          radius: CampaignCard.radius,
          shade: colors.isDark ? colors.background : colors.textPrimary,
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final c = visible[i];
              return Padding(
                key: ValueKey('campaign-${c.id}'),
                padding: const EdgeInsets.only(bottom: _cardGap),
                child: FadeSlideIn(
                  index: i + 2,
                  child: CampaignCard(
                    campaign: c,
                    fillHeight: true,
                    onTap: () => _onStackedCardTap(context, i, c),
                  ),
                ),
              );
            },
            childCount: visible.length,
          ),
        ),
      ),
    ];
  }

  /// The plain feed: filter and cards scroll together.
  List<Widget> _listSlivers({
    required List<Campaign> visible,
    required FeedFilter filter,
    required bool showFilter,
    required EdgeInsets Function({double top}) pad,
  }) =>
      [
        if (showFilter)
          SliverPadding(
            key: const ValueKey('feed-filter'),
            padding: pad(top: AppSpacing.md),
            sliver: SliverToBoxAdapter(child: _filterBar(filter)),
          ),
        SliverPadding(
          key: const ValueKey('feed-list'),
          padding: pad(top: AppSpacing.lg),
          // Keyed by filter, like the pile.
          sliver: SliverList.separated(
            key: ValueKey('feed-list-${filter.name}'),
            itemCount: visible.length,
            separatorBuilder: (_, __) => const SizedBox(height: _cardGap),
            itemBuilder: (context, i) {
              final c = visible[i];
              return FadeSlideIn(
                key: ValueKey('campaign-${c.id}'),
                index: i + 2,
                child: CampaignCard(
                  campaign: c,
                  onTap: () => _openCampaign(c),
                ),
              );
            },
          ),
        ),
      ];
}

/// Scroll room under the last card of the pile, with a line saying that it
/// is the last one when there is space for it above the tab bar.
class _StackTail extends StatelessWidget {
  const _StackTail({required this.height, required this.bottomPad});

  final double height;
  final double bottomPad;

  /// Room (at 1.0x text) the line needs.
  static const double _noteRoom = 56;

  @override
  Widget build(BuildContext context) {
    final room = height - bottomPad;
    final fits = room >= MediaQuery.textScalerOf(context).scale(_noteRoom);
    return SizedBox(
      height: height,
      child: fits
          ? Padding(
              padding: const EdgeInsets.fromLTRB(AppLayout.screenPadding,
                  AppSpacing.sm, AppLayout.screenPadding, 0),
              child: Text(
                kFeedEndNote,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.caption,
              ),
            )
          : null,
    );
  }
}
