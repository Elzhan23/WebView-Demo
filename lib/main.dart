import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: WebViewPage());
  }
}

class WebViewPage extends StatefulWidget {
  WebViewPage({super.key});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late final WebViewController controller;
  String receivedMessage = '';

  int loadingProgress = 0;
  String currentUrl = '';

  Future<void> getPageTitle() async {
    final result = await controller.runJavaScriptReturningResult(
      'document.title',
    );

    print('Page title: $result');
  }

  @override
  void initState() {
    super.initState();

    initializeWebView();
  }

  Future<void> initializeWebView() async {
    controller = WebViewController();

    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);

    await controller.addJavaScriptChannel(
      'FlutterChannel',
      onMessageReceived: (JavaScriptMessage message) {
        setState(() {
          receivedMessage = message.message;
        });

        print('Message from JavaScript: ${message.message}');
      },
    );

    await controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (progress) {
          setState(() {
            loadingProgress = progress;
          });
        },
        onPageStarted: (url) {
          print('Page started: $url');
        },
        onPageFinished: (url) {
          print('Page finished: $url');
        },
        onUrlChange: (change) {
          print('URL changed: ${change.url}');
        },
        onWebResourceError: (error) {
          print('WebView error: ${error.description}');
        },
      ),
    );

    await controller.loadFlutterAsset('assets/web/index.html');
  }

  Future<void> getCurrentUrl() async {
    final url = await controller.currentUrl();

    setState(() {
      currentUrl = url ?? '';
    });

    print('Current URL: $url');
  }

  Future<void> runJavaScript() async {
    await controller.runJavaScript("""
    document.querySelectorAll('h1').forEach(function(element) {
      element.style.color = 'red';
    });
  """);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('WebView Demo'),
        actions: [
          IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () async {
              if (await controller.canGoBack()) {
                await controller.goBack();
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.arrow_forward),
            onPressed: () async {
              if (await controller.canGoForward()) {
                await controller.goForward();
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.language),

            onPressed: () {
              controller.loadRequest(Uri.parse('https://www.wikipedia.org'));
            },
          ),
          IconButton(icon: const Icon(Icons.title), onPressed: getPageTitle),
          IconButton(icon: const Icon(Icons.code), onPressed: runJavaScript),
          IconButton(icon: Icon(Icons.info_outline), onPressed: getCurrentUrl),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              controller.reload();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (loadingProgress < 100)
            LinearProgressIndicator(value: loadingProgress / 100),

          Container(
            width: double.infinity,
            padding: EdgeInsets.all(8),
            child: Text(
              currentUrl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13),
            ),
          ),

          Expanded(child: WebViewWidget(controller: controller)),
        ],
      ),
    );
  }
}
