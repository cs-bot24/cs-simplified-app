import 'package:flutter/material.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: 'Loading',
      child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
    ),
  );
}
