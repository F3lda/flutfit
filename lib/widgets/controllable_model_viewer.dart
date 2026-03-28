import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

/// A controllable 3D model viewer that supports play/pause without
/// reloading the WebView. Uses Google's <model-viewer> web component.
class ControllableModelViewer extends StatefulWidget {
  final String src;
  final String? animationName;
  final Color backgroundColor;
  final bool autoRotate;

  const ControllableModelViewer({
    super.key,
    required this.src,
    this.animationName,
    this.backgroundColor = const Color(0xFF16213E),
    this.autoRotate = true,
  });

  @override
  State<ControllableModelViewer> createState() =>
      ControllableModelViewerState();
}

class ControllableModelViewerState extends State<ControllableModelViewer> {
  late final WebViewController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.backgroundColor);
    _loadModel();
  }

  Future<void> _loadModel() async {
    // Load the GLB as a base64 data URI so it works from the HTML string
    final bytes = await rootBundle.load(widget.src);
    final base64 = base64Encode(bytes.buffer.asUint8List());
    final dataUri = 'data:model/gltf-binary;base64,$base64';

    final bgHex =
        '#${widget.backgroundColor.value.toRadixString(16).padLeft(8, '0').substring(2)}';
    final animAttr = widget.animationName != null
        ? 'animation-name="${widget.animationName}"'
        : '';

    final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <script type="module" src="https://ajax.googleapis.com/ajax/libs/model-viewer/3.5.0/model-viewer.min.js"></script>
  <style>
    body { margin: 0; overflow: hidden; background: $bgHex; }
    model-viewer {
      width: 100%; height: 100vh;
      background: $bgHex;
      --poster-color: $bgHex;
    }
  </style>
</head>
<body>
  <model-viewer
    id="mv"
    src="$dataUri"
    alt="3D exercise figure"
    $animAttr
    camera-controls
    ${widget.autoRotate ? 'auto-rotate' : ''}
    style="width:100%;height:100%;"
  ></model-viewer>
  <script>
    const mv = document.getElementById('mv');
    // Start paused (standing pose)
    mv.addEventListener('load', () => {
      mv.pause();
    });
  </script>
</body>
</html>
''';

    await _controller.loadHtmlString(html);
    setState(() => _ready = true);
  }

  /// Play the animation.
  Future<void> play() async {
    if (!_ready) return;
    await _controller.runJavaScript('document.getElementById("mv").play()');
  }

  /// Pause the animation (model freezes in current pose).
  Future<void> pause() async {
    if (!_ready) return;
    await _controller.runJavaScript('document.getElementById("mv").pause()');
  }

  /// Reset animation to the start and pause (standing pose).
  Future<void> resetToStart() async {
    if (!_ready) return;
    await _controller.runJavaScript('''
      const mv = document.getElementById("mv");
      mv.currentTime = 0;
      mv.pause();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
