import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
  String _debugInfo = 'Loading...';

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF16213E))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (url) {
          setState(() {
            _ready = true;
            _debugInfo = 'Page loaded: $url';
          });
          if (widget.animationName != null) {
            _webController.runJavaScript(
              'document.getElementById("mv").animationName = "${widget.animationName}";',
            );
          }
        },
        onWebResourceError: (error) {
          setState(() {
            _debugInfo = 'Error: ${error.description} (${error.errorCode})';
          });
        },
      ));
    _startServer();
  }

  Future<void> _startServer() async {
    try {
      // Load assets into memory
      final ByteData glbByteData =
          await rootBundle.load('assets/models/humanoid.glb');
      final Uint8List glbBytes = glbByteData.buffer.asUint8List(
        glbByteData.offsetInBytes,
        glbByteData.lengthInBytes,
      );
      final String htmlString =
          await rootBundle.loadString('assets/viewer.html');
      final List<int> htmlBytes = utf8.encode(htmlString);

      // Start local HTTP server on loopback
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = _server!.port;

      setState(() => _debugInfo = 'Server on port $port');

      _server!.listen((HttpRequest request) async {
        final path = request.uri.path;
        try {
          if (path == '/' || path == '/viewer.html') {
            request.response.headers
                .set('Content-Type', 'text/html; charset=utf-8');
            request.response.headers
                .set('Content-Length', htmlBytes.length.toString());
            request.response.add(htmlBytes);
            await request.response.close();
          } else if (path == '/models/humanoid.glb') {
            request.response.headers
                .set('Content-Type', 'application/octet-stream');
            request.response.headers
                .set('Content-Length', glbBytes.length.toString());
            request.response.add(glbBytes);
            await request.response.close();
          } else {
            request.response.statusCode = 404;
            await request.response.close();
          }
        } catch (e) {
          try {
            request.response.statusCode = 500;
            await request.response.close();
          } catch (_) {}
        }
      });

      // Load the page
      _webController.loadRequest(Uri.parse('http://127.0.0.1:$port/'));
    } catch (e) {
      setState(() => _debugInfo = 'Server error: $e');
    }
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
    return Stack(
      children: [
        WebViewWidget(controller: _webController),
        // Temporary debug overlay
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: Colors.black54,
            child: Text(
              _debugInfo,
              style: const TextStyle(color: Colors.yellow, fontSize: 9),
            ),
          ),
        ),
      ],
    );
  }
}
