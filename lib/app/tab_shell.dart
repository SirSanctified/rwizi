import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../features/activity/view/activity_page.dart';
import '../../features/card/view/card_page.dart';
import '../../core/navigation/app_tabs.dart';
import '../../features/dashboard/view/home_page.dart';
import '../../features/profile/view/profile_page.dart';

/// The signed-in app: four tabs, each with its own Navigator, so each keeps
/// its history while you switch.
///
/// - A detail screen (a transaction from Activity) uses Navigator.of(context),
///   which is the tab's Navigator, so the bar stays visible.
/// - A full-screen flow (Send money, KYC) uses
///   Navigator.of(context, rootNavigator: true), which covers the bar.
class TabShell extends StatefulWidget {
  const TabShell({super.key});

  @override
  State<TabShell> createState() => _TabShellState();
}

class _TabShellState extends State<TabShell> {
  /// Windows shorter than this are a phone on its side: Material's compact
  /// height.
  static const double _shortMaxHeight = 480;

  static final List<_Tab> _tabs = <_Tab>[
    _Tab('Home', Icons.home_outlined, Icons.home, HomePage()),
    const _Tab(
      'Activity',
      Icons.receipt_long_outlined,
      Icons.receipt_long,
      ActivityPage(),
    ),
    const _Tab(
      'Card',
      Icons.credit_card_outlined,
      Icons.credit_card,
      CardPage(),
    ),
    const _Tab('Profile', Icons.person_outline, Icons.person, ProfilePage()),
  ];

  // GlobalKeys must survive rebuilds, so they live in State.
  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    _tabs.length,
    (_) => GlobalKey<NavigatorState>(),
  );

  int _index = 0;

  // Tabs are built the first time they're visited, then kept alive.
  final Set<int> _visited = <int>{0};

  void _select(int index) {
    if (index == _index) {
      // Tapping the current tab again returns to its first screen.
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  /// Back, in three steps: pop inside the tab; otherwise go to Home;
  /// otherwise leave the app.
  void _onBack(bool didPop, Object? result) {
    if (didPop) return;
    final tab = _navigatorKeys[_index].currentState;
    if (tab != null && tab.canPop()) {
      tab.pop();
    } else if (_index != 0) {
      _select(0);
    } else {
      SystemNavigator.pop(); // Android leaves the app; iOS ignores it
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = AppTabs(
      select: (tab) => _select(tab.index),
      child: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            if (_visited.contains(i))
              Navigator(
                key: _navigatorKeys[i],
                onGenerateInitialRoutes: (navigator, initialRoute) => [
                  MaterialPageRoute<void>(builder: (_) => _tabs[i].root),
                ],
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    );

    final size = RwWindowSize.of(context);
    final Widget layout = size == RwWindowSize.compact
        ? Scaffold(
            body: tabs,
            bottomNavigationBar: _BottomBar(
              index: _index,
              tabs: _tabs,
              onSelected: _select,
            ),
          )
        : Scaffold(
            body: Row(
              children: [
                _Rail(
                  index: _index,
                  tabs: _tabs,
                  // Labels beside the icons take 256 dp: fine on a tablet,
                  // too much on a phone on its side, which can be an
                  // expanded window (900 dp wide) but is under 480 dp tall.
                  extended:
                      size == RwWindowSize.expanded &&
                      MediaQuery.sizeOf(context).height >= _shortMaxHeight,
                  onSelected: _select,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _TabArea(child: tabs)),
              ],
            ),
          );

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: layout,
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.root);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget root;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.index,
    required this.tabs,
    required this.onSelected,
  });

  final int index;
  final List<_Tab> tabs;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The designs draw a hairline above the bar.
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: RwTokens.of(context).line)),
      ),
      // Tab labels stop growing at 130%, so 200% text can't overflow the bar.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelected,
          destinations: [
            for (final tab in tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.index,
    required this.tabs,
    required this.extended,
    required this.onSelected,
  });

  final int index;
  final List<_Tab> tabs;
  final bool extended;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    // No SafeArea around it: the rail keeps clear of the notch on its own
    // side by itself, and in a right-to-left language that's the right.
    return NavigationRail(
      selectedIndex: index,
      onDestinationSelected: onSelected,
      extended: extended,
      // A phone on its side is under 400 dp tall, less still with large
      // text: scroll rather than overflow.
      scrollable: true,
      // An extended rail shows labels beside the icons by itself.
      labelType: extended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      destinations: [
        for (final tab in tabs)
          NavigationRailDestination(
            icon: Icon(tab.icon),
            selectedIcon: Icon(tab.selectedIcon),
            label: Text(tab.label),
          ),
      ],
    );
  }
}

/// The tabs beside the rail.
///
/// The rail already keeps clear of the notch or camera cutout on its side,
/// so that inset is taken out here. Otherwise every screen's SafeArea pads
/// for it a second time, leaving a gap between the rail and the content.
///
/// It also tells the screens how wide they are: see [TabAreaWidth].
class _TabArea extends StatelessWidget {
  const _TabArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return MediaQuery.removePadding(
      context: context,
      // The rail's side: the left, or the right in a right-to-left language.
      removeLeft: !rtl,
      removeRight: rtl,
      child: LayoutBuilder(
        builder: (context, constraints) => TabAreaWidth(
          // Less the insets that are left, which each screen's SafeArea pads.
          width:
              constraints.maxWidth - MediaQuery.paddingOf(context).horizontal,
          child: child,
        ),
      ),
    );
  }
}
