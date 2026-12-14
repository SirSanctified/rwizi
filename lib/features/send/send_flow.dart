import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';

import 'bloc/send_cubit.dart';
import 'view/send_amount_page.dart';

/// Where the person went when the flow closed. The Send tab opened the
/// flow, so it does the moving: the flow sits above the tabs and can't
/// switch them itself.
sealed class SendExit {
  const SendExit();
}

/// Done, or Back to home.
final class SendExitHome extends SendExit {
  const SendExitHome();
}

/// Track transfer: open its details.
final class SendExitTrack extends SendExit {
  const SendExitTrack(this.transferId);

  final String transferId;
}

/// Change, or Choose another recipient: back to the search.
final class SendExitRecipients extends SendExit {
  const SendExitRecipients();
}

/// Amount, review, PIN and result for one recipient. One route from
/// outside; inside, its own Navigator, with the cubit above it so every
/// step shares it. The same shape as KycFlow.
///
/// Open it on the app's Navigator so it covers the tab bar:
/// `Navigator.of(context, rootNavigator: true).push(SendFlow.route(...))`
class SendFlow extends StatefulWidget {
  const SendFlow({required this.recipient, super.key});

  final Recipient recipient;

  static Route<SendExit> route(Recipient recipient) {
    return MaterialPageRoute<SendExit>(
      builder: (_) => SendFlow(recipient: recipient),
    );
  }

  @override
  State<SendFlow> createState() => _SendFlowState();
}

class _SendFlowState extends State<SendFlow> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SendCubit(
        recipient: widget.recipient,
        wallets: context.read<WalletRepository>(),
        transfers: context.read<TransferRepository>(),
        pins: context.read<PinRepository>(),
      )..load(),
      child: NavigatorPopHandler<Object?>(
        // Back pops a step inside the flow first; on the amount screen, the
        // app's Navigator closes the whole flow.
        onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
        child: Navigator(
          key: _navigatorKey,
          onGenerateInitialRoutes: (navigator, initialRoute) => [
            MaterialPageRoute<void>(builder: (_) => const SendAmountPage()),
          ],
        ),
      ),
    );
  }
}

/// Closes the flow from any step. Inside the flow, Navigator.of(context) is
/// the flow's own; this uses the app's.
void leaveSendFlow(BuildContext context, [SendExit? exit]) {
  Navigator.of(context, rootNavigator: true).pop(exit);
}
