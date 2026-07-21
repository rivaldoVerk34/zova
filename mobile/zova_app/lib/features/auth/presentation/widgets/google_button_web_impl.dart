import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;
import 'package:google_sign_in_web/google_sign_in_web.dart';

Widget buildGoogleWebButton() {
  return web.renderButton(
    configuration: GSIButtonConfiguration(
      theme: GSIButtonTheme.filledBlue,
      size: GSIButtonSize.large,
      shape: GSIButtonShape.rectangular,
      minimumWidth: 300,
    ),
  );
}
