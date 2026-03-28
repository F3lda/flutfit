import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Wraps model_viewer_plus's ModelViewer with play/pause/reset control
/// via the underlying WebViewController. No WebView reloads needed.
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
  WebViewController? _webViewController;

  void _onWebViewCreated(WebViewController controller) {
    _webViewController = controller;
  }

  /// Play the current animation.
  Future<void> play() async {
    final name = widget.animationName;
    if (_webViewController == null || name == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (mv) { mv.animationName = '$name'; mv.play(); }
      })();
    ''');
  }

  /// Pause the animation at the current frame.
  Future<void> pause() async {
    if (_webViewController == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (mv) { mv.pause(); }
      })();
    ''');
  }

  /// Reset to frame 0 and pause (standing pose).
  Future<void> resetToStart() async {
    if (_webViewController == null) return;
    await _webViewController!.runJavaScript('''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (mv) { mv.currentTime = 0; mv.pause(); }
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return ModelViewer(
      src: 'assets/models/humanoid.glb',
      alt: '3D exercise figure',
      animationName: widget.animationName,
      autoPlay: false,
      autoRotate: true,
      cameraControls: true,
      backgroundColor: const Color(0xFF16213E),
      relatedJs: '''
        // Pause animation on load so model stands still by default
        document.querySelector('model-viewer')
          .addEventListener('load', function() { this.pause(); });
      ''',
      onWebViewCreated: _onWebViewCreated,
    );
  }
}
