import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

/// A controllable 3D model viewer using Google's <model-viewer> web component.
/// Runs a local HTTP server to serve assets, and controls animation via JS.
class ControllableModelViewer extends StatefulWidget {
  final String? animationName;

  const ControllableModelViewer({
    super.key,
    this.animationName,
  });

  @override
  State<ControllableModelViewer> createState() =>
      ControllableModelViewerState();
}

class ControllableModelViewerState extends State<ControllableModelViewer> {
  late final WebViewController _webController;
  HttpServer? _server;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF16213E))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          _ready = true;
          if (widget.animationName != null) {
            _webController.runJavaScript(
              'document.getElementById("mv").animationName = "${widget.animationName}";',
            );
          }
        },
      ));
    _startServer();
  }

  Future<void> _startServer() async {
    // Load assets into memory
    final glbBytes = await rootBundle.load('assets/models/humanoid.glb');
    final htmlString = await rootBundle.loadString('assets/viewer.html');

    // Start local HTTP server
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = _server!.port;

    _server!.listen((request) {
      final path = request.uri.path;
      if (path == '/' || path == '/viewer.html') {
        request.response
          ..headers.contentType = ContentType.html
          ..add(htmlString.codeUnits)
          ..close();
      } else if (path == '/models/humanoid.glb') {
        request.response
          ..headers.contentType = ContentType.binary
          ..headers.set('Content-Length', glbBytes.lengthInBytes.toString())
          ..add(glbBytes.buffer.asUint8List())
          ..close();
      } else {
        request.response
          ..statusCode = 404
          ..close();
      }
    });

    // Load the page from our local server
    _webController.loadRequest(Uri.parse('http://127.0.0.1:$port/'));
  }

  /// Play the current animation.
  Future<void> play() async {
    if (!_ready) return;
    if (widget.animationName != null) {
      await _webController.runJavaScript(
        'playAnimation("${widget.animationName}");',
      );
    }
  }

  /// Pause the animation at the current frame.
  Future<void> pause() async {
    if (!_ready) return;
    await _webController.runJavaScript('pauseAnimation();');
  }

  /// Reset to frame 0 and pause (standing pose).
  Future<void> resetToStart() async {
    if (!_ready) return;
    await _webController.runJavaScript('resetAnimation();');
  }

  @override
  void dispose() {
    _server?.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _webController);
  }
}
