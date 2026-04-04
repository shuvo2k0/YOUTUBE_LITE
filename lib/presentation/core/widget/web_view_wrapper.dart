import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_lite/core/constants/app_colors.dart';
import 'package:youtube_lite/presentation/core/widget/full_screen_loading_overlay.dart';

class WebViewWrapper extends StatefulWidget {
  const WebViewWrapper({super.key, required this.url, required this.title});
  final String url;
  final String title;

  @override
  State<WebViewWrapper> createState() => _WebViewWrapperState();
}

class _WebViewWrapperState extends State<WebViewWrapper> {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Only update if it's not already true to avoid spamming the notifier
            if (progress < 100 && !_isLoading.value) {
              _isLoading.value = true;
            }
          },
          onPageStarted: (String url) {
            _isLoading.value = true;
          },
          onPageFinished: (String url) {
            _isLoading.value = false;

            // FIXED: Injecting CSS is much safer than querying DOM elements.
            // This guarantees the elements stay hidden even if YouTube loads them dynamically later.
            _controller.runJavaScript('''
              var style = document.createElement('style');
              style.innerHTML = `
                ytm-mobile-topbar-renderer { display: none !important; }
                ytm-pivot-bar-renderer { display: none !important; }
                body { margin: 0 !important; padding: 0 !important; }
              `;
              document.head.appendChild(style);
            ''');
          },
          onWebResourceError: (WebResourceError error) {
            _isLoading.value = false;
            debugPrint('WebView error: ${error.description}');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Added <bool> for type safety
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      // FIXED: Caching the Scaffold in the 'child' parameter prevents the entire
      // WebView from needlessly rebuilding every time the loading state changes.
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 20,
            ),
          ),
          backgroundColor: AppColors.backgroundDark,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
      builder: (context, isLoading, cachedChild) {
        return FullScreenLoadingOverlay(
          isLoading: isLoading,
          child: cachedChild!,
        );
      },
    );
  }
}