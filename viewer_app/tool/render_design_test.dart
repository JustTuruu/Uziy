// Manual visual review: flutter test tool/render_design_test.dart
//   --dart-define=UI_PREVIEW_FONT=/absolute/path/to/a/Cyrillic/font.ttf
// Fixtures are local to this renderer; the app continues to use its API.
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viewer_app/models/reward.dart';
import 'package:viewer_app/models/campaign.dart';
import 'package:viewer_app/models/payout_request.dart';
import 'package:viewer_app/models/view_history_item.dart';
import 'package:viewer_app/models/voucher.dart';
import 'package:viewer_app/models/user.dart';
import 'package:viewer_app/screens/auth/birth_date_picker.dart';
import 'package:viewer_app/screens/auth/login_screen.dart';
import 'package:viewer_app/screens/auth/register_screen.dart';
import 'package:viewer_app/screens/home/feed_logic.dart';
import 'package:viewer_app/screens/home/feed_widgets.dart';
import 'package:viewer_app/screens/home/guest_gate_sheet.dart';
import 'package:viewer_app/screens/profile/profile_widgets.dart';
import 'package:viewer_app/screens/survey/survey_widgets.dart';
import 'package:viewer_app/screens/wallet/payout_request_screen.dart';
import 'package:viewer_app/screens/wallet/voucher_widgets.dart';
import 'package:viewer_app/screens/wallet/wallet_logic.dart';
import 'package:viewer_app/screens/wallet/wallet_widgets.dart';
import 'package:viewer_app/widgets/ui.dart';
import 'package:viewer_app/widgets/app_nav_bar.dart';
import 'package:viewer_app/widgets/nav_glyphs.dart';
import 'package:viewer_app/screens/survey/mood_logic.dart';
import 'package:viewer_app/screens/survey/mood_slider.dart';
import 'package:viewer_app/screens/profile/help_content.dart';
import 'package:viewer_app/screens/profile/help_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fontPath = String.fromEnvironment('UI_PREVIEW_FONT');
  setUpAll(() async {
    if (fontPath.isEmpty) {
      throw StateError(
          'Supply UI_PREVIEW_FONT for readable Cyrillic previews.');
    }
    final bytes = File(fontPath).readAsBytesSync();
    await (FontLoader('Ahem')
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
    await (FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });

  final campaigns = Campaign.mockFeed();
  final historyNow = DateTime(2026, 10, 21, 12);
  Voucher voucher({
    String title = '1 кофе үнэгүй',
    String company = 'Шинэ Кофе',
    VoucherStatus status = VoucherStatus.active,
  }) =>
      Voucher(
        code: '48271935',
        title: title,
        terms: 'Дурын салбарт, нэг удаа',
        companyName: company,
        validUntil: DateTime(2027, 1, 31),
        status: status,
        issuedAt: DateTime(2026, 12, 26),
        usedAt: status == VoucherStatus.used ? DateTime(2026, 12, 28) : null,
      );
  const coffee = Campaign(
    id: 4,
    companyName: 'Шинэ Кофе',
    videoUrl: '',
    title: 'Кофены судалгаа',
    durationSeconds: 0,
    rewardPerUser: 0,
    hasVideo: false,
    voucherTitle: '1 кофе үнэгүй',
  );
  const user = AppUser(
      id: 1,
      phoneNumber: '88112233',
      role: UserRole.viewer,
      balance: 12400,
      isVerified: true,
      age: 24,
      city: 'Улаанбаатар',
      gender: Gender.female);
  Widget page(List<Widget> children, {int tab = 0}) => Scaffold(
        extendBody: true,
        body: SafeArea(
            child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children),
        )),
        bottomNavigationBar:
            AppNavBar(currentIndex: tab, onTap: (_) {}, items: const [
          AppNavItem(glyph: NavGlyphKind.home, label: 'Нүүр'),
          AppNavItem(glyph: NavGlyphKind.wallet, label: 'Хэтэвч'),
          AppNavItem(icon: Icons.person_outline_rounded, label: 'Профайл'),
        ]),
      );
  Map<String, Widget> screens(BuildContext context) => {
        'home': page([
          FeedHeader(balance: 12400, onBalanceTap: () {}),
          const SizedBox(height: 20),
          EarningsHeroCard(summary: summarizeFeed(campaigns)),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Шинээр нэмэгдсэн'),
          const SizedBox(height: 16),
          FeedFilterBar(value: FeedFilter.all, onChanged: (_) {}),
          const SizedBox(height: 16),
          CampaignCard(campaign: campaigns.first, onTap: () {}),
        ]),
        'wallet': page([
          Text('Хэтэвч', style: context.textStyles.display),
          const SizedBox(height: 24),
          WalletBalanceCard(
              balance: user.balance,
              verified: true,
              phoneNumber: user.phoneNumber,
              holderName: walletCardName(lastName: 'Бат', firstName: 'Сараа'),
              progress: payoutProgress(user.balance)),
          const SizedBox(height: 16),
          AppButton(
              label: 'Мөнгө шилжүүлэх',
              icon: Icons.account_balance_rounded,
              variant: AppButtonVariant.tonal,
              onPressed: () {}),
        ], tab: 1),
        'wallet-history': page([
          WalletHistorySection(
            now: historyNow,
            rewards: [
              ViewHistoryItem(
                  campaignId: 1,
                  title: 'Шинэ 5G багц',
                  companyName: 'MobiCom',
                  rewardPaid: 700,
                  watchedAt: historyNow.subtract(const Duration(hours: 1))),
              ViewHistoryItem(
                  campaignId: 2,
                  title: 'Хадгаламжийн судалгаа',
                  companyName: 'Голомт банк',
                  rewardPaid: 500,
                  watchedAt: historyNow.subtract(const Duration(days: 1))),
            ],
            payouts: [
              PayoutRequest(
                  id: 1,
                  amount: 5000,
                  bank: 'Хаан банк',
                  status: PayoutStatus.approved,
                  requestedAt: historyNow.subtract(const Duration(hours: 3)),
                  decidedAt: historyNow.subtract(const Duration(hours: 2))),
              PayoutRequest(
                  id: 2,
                  amount: 3000,
                  bank: 'Голомт банк',
                  status: PayoutStatus.rejected,
                  rejectReason: 'Нэр таарахгүй',
                  requestedAt: historyNow.subtract(const Duration(days: 2))),
            ],
          ),
        ], tab: 1),
        'vouchers': page([
          VoucherSection(
            vouchers: [
              voucher(),
              voucher(
                  title: 'Бүх төрлийн боовонд 20% хөнгөлөлт',
                  company: 'Талх Чихэр'),
              voucher(status: VoucherStatus.used),
            ],
            onOpen: (_) {},
          ),
          const SizedBox(height: 24),
          CampaignCard(campaign: coffee, onTap: () {}),
        ], tab: 1),
        'voucher-ticket': page([
          VoucherSheet(voucher: voucher()),
        ], tab: 1),
        'voucher-ticket-used': page([
          VoucherSheet(voucher: voucher(status: VoucherStatus.used)),
        ], tab: 1),
        'voucher-reward': page([
          RewardCelebration(reward: 700, voucher: voucher(), onContinue: () {}),
        ]),
        'mood-faces': page([
          Text('Үнэлгээ', style: context.textStyles.title),
          const SizedBox(height: 16),
          for (var i = 0; i < kMoodSteps; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                SizedBox(
                  width: 120,
                  height: 82,
                  child: CustomPaint(
                      painter: MoodFacePainter(i / (kMoodSteps - 1),
                          dark: context.colors.isDark)),
                ),
                const SizedBox(width: 16),
                Text(kMoodLabels[i], style: context.textStyles.title),
              ]),
            ),
        ], tab: 0),
        'mood-slider': page([
          MoodSlider(labels: kMoodLabels, selectedIndex: 4, onChanged: (_) {}),
        ], tab: 0),
        'help': page([
          Text('Тусламж', style: context.textStyles.pageTitle),
          const SizedBox(height: 16),
          const HelpChat(items: kFaqItems),
        ], tab: 2),
        'profile': page([
          ProfileBody(
              user: user,
              onLogout: () {},
              onBalanceTap: () {},
              onHistoryTap: () {})
        ], tab: 2),
        'survey': Scaffold(
          appBar: AppBar(
              title: const Text('Судалгаа'), leading: const BackButton()),
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('Асуулт 1 / 3',
                            style: context.textStyles.label)),
                    const RewardChip(reward: Reward(700))
                  ]),
                  const SizedBox(height: 16),
                  const SegmentedProgress(total: 3, current: 0),
                  const SizedBox(height: 36),
                  Text('Та ямар төрлийн контент сонирхдог вэ?',
                      style: context.textStyles.displaySmall),
                  const SizedBox(height: 12),
                  Text('Өөрт хамгийн тохирох нэг хариултыг сонгоно уу.',
                      style: context.textStyles.bodySmall),
                  const SizedBox(height: 28),
                  for (final (index, label) in [
                    'Технологи, шинэ бүтээгдэхүүн',
                    'Аялал, чөлөөт цаг',
                    'Санхүү, өдөр тутмын хэрэглээ'
                  ].indexed) ...[
                    OptionTile(
                        label: label,
                        index: index,
                        selected: index == 0,
                        onTap: () {}),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 28),
                  AppButton(
                      label: 'Үргэлжлүүлэх',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () {}),
                ],
              )),
        ),
        'campaign': Scaffold(
          body: SafeArea(
              child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Танд зориулсан', style: context.textStyles.title),
                const SizedBox(height: 20),
                CampaignCard(campaign: campaigns.first, onTap: () {}),
                const SizedBox(height: 20),
                CampaignCard(campaign: campaigns.last, onTap: () {}),
              ],
            ),
          )),
        ),
        'birth-date': Scaffold(
          backgroundColor: Colors.black54,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              color: Theme.of(context).bottomSheetTheme.backgroundColor ??
                  Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: Padding(
                padding: const EdgeInsets.only(top: 36),
                child: BirthDateSheet(
                  initial: DateTime(2006, 10, 22),
                  first: DateTime(1946),
                  last: DateTime(2013),
                  now: DateTime(2026, 10, 22),
                ),
              ),
            ),
          ),
        ),
        'payout': const PayoutRequestScreen(firstPayout: true),
        'guest-gate': const Scaffold(body: Center(child: GuestGateSheet())),
        'login': const LoginScreen(),
        'register': const RegisterScreen(),
      };
  const dark = bool.fromEnvironment('UI_PREVIEW_DARK');
  for (final name in [
    'home',
    'wallet',
    'wallet-history',
    'vouchers',
    'voucher-ticket',
    'voucher-ticket-used',
    'voucher-reward',
    'mood-faces',
    'mood-slider',
    'help',
    'profile',
    'survey',
    'payout',
    'guest-gate',
    'login',
    'register',
    'birth-date',
    'campaign'
  ]) {
    testWidgets('render $name', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      final theme = dark ? AppTheme.dark() : AppTheme.light();
      const styles = AppTypography(AppPalette(dark));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
          appBarTheme: theme.appBarTheme.copyWith(
            titleTextStyle: styles.title.copyWith(fontFamily: 'Roboto'),
          ),
          textButtonTheme: TextButtonThemeData(
              style: theme.textButtonTheme.style!.copyWith(
            textStyle: WidgetStatePropertyAll(
                styles.label.copyWith(fontFamily: 'Roboto')),
          )),
        ),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!),
        home: RepaintBoundary(
            key: key,
            child: Builder(builder: (context) => screens(context)[name]!)),
      ));
      await tester.runAsync(() => precacheImage(
          const AssetImage('assets/logo.png'), key.currentContext!));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final output =
            File('build/design-preview/$name${dark ? '-dark' : ''}.png');
        await output.parent.create(recursive: true);
        await output.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
