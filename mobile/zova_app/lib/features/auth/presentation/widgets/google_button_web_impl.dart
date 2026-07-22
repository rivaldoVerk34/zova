import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'package:google_identity_services_web/id.dart' as gis_id;
import 'package:google_identity_services_web/loader.dart' as gis_loader;

typedef GoogleCredentialCallback = void Function(String idToken);

Widget buildGoogleWebButton({required GoogleCredentialCallback onCredential}) {
  return _GoogleWebButton(onCredential: onCredential);
}

class _GoogleWebButton extends StatefulWidget {
  final GoogleCredentialCallback onCredential;
  const _GoogleWebButton({required this.onCredential});

  @override
  State<_GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<_GoogleWebButton> {
  static const _viewType = 'zova-google-signin-button';
  static bool _viewTypeRegistered = false;
  final web.HTMLDivElement _container = web.document.createElement('div') as web.HTMLDivElement;
  bool _rendered = false;

  @override
  void initState() {
    super.initState();
    if (!_viewTypeRegistered) {
      ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) => _container);
      _viewTypeRegistered = true;
    }
    _init();
  }

  Future<void> _init() async {
    await gis_loader.loadWebSdk();

    gis_id.id.initialize(gis_id.IdConfiguration(
      client_id: '301111849182-v0grk7uerk4oa8j3r6jb0f15193n5p2a.apps.googleusercontent.com',
      callback: (gis_id.CredentialResponse response) {
        final token = response.credential;
        if (token != null) widget.onCredential(token);
      },
    ));

    if (!_rendered && mounted) {
      gis_id.id.renderButton(_container, gis_id.GsiButtonConfiguration(
        theme: gis_id.ButtonTheme.filled_blue,
        size: gis_id.ButtonSize.large,
        shape: gis_id.ButtonShape.rectangular,
        width: 320,
      ));
      _rendered = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 44,
      width: 320,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
