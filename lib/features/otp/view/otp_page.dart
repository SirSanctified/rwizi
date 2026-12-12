import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';
import 'package:rwizi/features/dashboard/view/home_page.dart';

class OtpPage extends StatelessWidget {
  const OtpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    RwSpace.lg,
                    RwSpace.sm,
                    RwSpace.lg,
                    RwSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: const [
                      _StepsIndicator(),
                      SizedBox(height: RwSpace.lg),
                      _OTPInputSection(),
                      SizedBox(height: RwSpace.lg),
                      _DemoNote(),
                      Spacer(),
                      SizedBox(height: RwSpace.lg),
                      _Action(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepsIndicator extends StatelessWidget {
  const _StepsIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      spacing: RwSpace.xs,
      children: [
        IconButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          icon: Icon(
            Icons.arrow_back,
            size: 24,
            color: RwTokens.of(context).ink,
          ),
        ),
        Expanded(child: RwStepIndicator(total: 4, current: 2)),
      ],
    );
  }
}

class _OTPInputSection extends StatelessWidget {
  const _OTPInputSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: const [
        Text('Enter the OTP sent to your email', style: RwType.body),
        SizedBox(height: RwSpace.sm),
        TextField(
          keyboardType: TextInputType.number,
          maxLength: 6,

          decoration: InputDecoration(labelText: 'OTP', hintText: '123456'),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action();

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => const Dashboard(), // TODO: Replace with PIN Create page once it exists.
          ),
        );
      },
      child: const Text('Verify'),
    );
  }
}

class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'This is a demo. The OTP is always 123456.',
      style: RwType.caption,
    );
  }
}
