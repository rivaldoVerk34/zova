import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const _fbAppId = '1528298955452706';
const _redirectUri = 'https://www.facebook.com/connect/login_success.html';

class FacebookOAuthService {
  static Future<String?> signIn(BuildContext context) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Facebook Login disponible sur mobile uniquement'),
        backgroundColor: Color(0xFF1877F2),
      ));
      return null;
    }

    final uri = Uri.https('www.facebook.com', '/dialog/oauth', {
      'client_id': _fbAppId,
      'redirect_uri': _redirectUri,
      'scope': 'email,public_profile',
      'response_type': 'token',
    });

    return await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => _OAuthWebView(url: uri.toString())),
    );
  }
}

class _OAuthWebView extends StatefulWidget {
  final String url;
  const _OAuthWebView({required this.url});
  @override State<_OAuthWebView> createState() => _OAuthWebViewState();
}

class _OAuthWebViewState extends State<_OAuthWebView> {
  late final WebViewController _ctrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) { if (mounted) setState(() => _loading = true); },
        onPageFinished: (url) {
          if (mounted) setState(() => _loading = false);
          if (url.contains('login_success.html') && url.contains('access_token=')) {
            final uri = Uri.parse(url.replaceFirst('#', '?'));
            final token = uri.queryParameters['access_token'];
            if (token != null && mounted) Navigator.pop(context, token);
          }
          if (url.contains('error=access_denied') && mounted) Navigator.pop(context, null);
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Facebook', style: TextStyle(color: Colors.white)),
      backgroundColor: const Color(0xFF1877F2),
      leading: IconButton(
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: () => Navigator.pop(context, null),
      ),
    ),
    body: Stack(children: [
      WebViewWidget(controller: _ctrl),
      if (_loading) const Center(child: CircularProgressIndicator(color: Color(0xFF1877F2))),
    ]),
  );
}
