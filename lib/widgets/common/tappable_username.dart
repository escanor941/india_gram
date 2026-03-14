import 'package:flutter/material.dart';

import '../../utils/profile_navigation.dart';

class TappableUsername extends StatelessWidget {
  final String username;
  final String? profileId;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const TappableUsername({
    super.key,
    required this.username,
    required this.profileId,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ProfileNavigation.openProfile(context, profileId),
      child: Text(
        username,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}

InlineSpan tappableUsernameSpan({
  required BuildContext context,
  required String username,
  required String? profileId,
  TextStyle? style,
}) {
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => ProfileNavigation.openProfile(context, profileId),
      child: Text(username, style: style),
    ),
  );
}
