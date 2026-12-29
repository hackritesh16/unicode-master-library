import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/unicode_fonts.dart';

/// True when running on a real Android device where the native Kotlin
/// `PlatformView` factories registered in `MainActivity` are available.
bool get isNativeAndroidTextAvailable =>
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android &&
    !Platform.environment.containsKey('FLUTTER_TEST');

/// UnicodePad-style edit box backed by a native Android `EditText` (Minikin
/// text shaper) on real Android devices, so complex multi-script combining
/// names render identically to UnicodePad without Flutter tofu boxes.
///
/// Falls back cleanly to a Flutter [TextField] in widget tests, non-Android
/// platforms, or when [useNative] is false.
class NativeUnicodeEditor extends StatefulWidget {
  const NativeUnicodeEditor({
    required this.controller,
    required this.textSize,
    required this.textColor,
    required this.underlineColor,
    required this.hintText,
    this.multiline = false,
    this.noKeyboard = false,
    this.useDeviceFont = false,
    this.useNative = true,
    this.fieldKey,
    super.key,
  });

  final TextEditingController controller;
  final double textSize;
  final Color textColor;
  final Color underlineColor;
  final String hintText;
  final bool multiline;
  final bool noKeyboard;
  final bool useDeviceFont;
  final bool useNative;
  final Key? fieldKey;

  @override
  State<NativeUnicodeEditor> createState() => _NativeUnicodeEditorState();
}

class _NativeUnicodeEditorState extends State<NativeUnicodeEditor> {
  MethodChannel? _channel;
  bool _updatingFromNative = false;
  String _lastSentText = '';
  int _lastSentStart = 0;
  int _lastSentEnd = 0;

  bool get _shouldUseNative =>
      widget.useNative && isNativeAndroidTextAvailable;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncToNative);
  }

  @override
  void didUpdateWidget(covariant NativeUnicodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncToNative);
      widget.controller.addListener(_syncToNative);
      _syncToNative();
    }
    if (oldWidget.textSize != widget.textSize ||
        oldWidget.textColor != widget.textColor ||
        oldWidget.hintText != widget.hintText ||
        oldWidget.multiline != widget.multiline ||
        oldWidget.noKeyboard != widget.noKeyboard) {
      _sendStyle();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncToNative);
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Map<String, Object?> _styleParams() => {
        'textSize': widget.textSize,
        'textColor': widget.textColor.toARGB32(),
        'hintColor': widget.textColor.withValues(alpha: 0.45).toARGB32(),
        'hint': widget.hintText,
        'multiline': widget.multiline,
        'noKeyboard': widget.noKeyboard,
      };

  Map<String, Object?> _creationParams() {
    final value = widget.controller.value;
    final len = value.text.length;
    final start = value.selection.isValid
        ? value.selection.start.clamp(0, len)
        : len;
    final end = value.selection.isValid
        ? value.selection.end.clamp(0, len)
        : len;
    _lastSentText = value.text;
    _lastSentStart = start;
    _lastSentEnd = end;
    return {
      ..._styleParams(),
      'text': value.text,
      'selectionStart': start,
      'selectionEnd': end,
    };
  }

  void _onPlatformViewCreated(int viewId) {
    final channel = MethodChannel(
      'unicode_master_library/native_edit_text_$viewId',
    );
    channel.setMethodCallHandler(_handleNativeCall);
    _channel = channel;
    _syncToNative();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (!mounted) return;
    final args = call.arguments as Map<dynamic, dynamic>?;
    if (args == null) return;
    if (call.method == 'onChanged') {
      final text = args['text'] as String? ?? '';
      final start = ((args['selectionStart'] as num?)?.toInt() ?? text.length)
          .clamp(0, text.length);
      final end = ((args['selectionEnd'] as num?)?.toInt() ?? start)
          .clamp(0, text.length);
      _lastSentText = text;
      _lastSentStart = start;
      _lastSentEnd = end;
      _updatingFromNative = true;
      try {
        widget.controller.value = TextEditingValue(
          text: text,
          selection: TextSelection(baseOffset: start, extentOffset: end),
        );
      } finally {
        _updatingFromNative = false;
      }
    } else if (call.method == 'onSelectionChanged') {
      final text = widget.controller.text;
      final start = ((args['selectionStart'] as num?)?.toInt() ?? text.length)
          .clamp(0, text.length);
      final end = ((args['selectionEnd'] as num?)?.toInt() ?? start)
          .clamp(0, text.length);
      if (start == _lastSentStart && end == _lastSentEnd) return;
      _lastSentStart = start;
      _lastSentEnd = end;
      _updatingFromNative = true;
      try {
        widget.controller.selection = TextSelection(
          baseOffset: start,
          extentOffset: end,
        );
      } finally {
        _updatingFromNative = false;
      }
    }
  }

  void _syncToNative() {
    if (_updatingFromNative) return;
    final channel = _channel;
    if (channel == null) return;
    final value = widget.controller.value;
    final len = value.text.length;
    final start = value.selection.isValid
        ? value.selection.start.clamp(0, len)
        : len;
    final end = value.selection.isValid
        ? value.selection.end.clamp(0, len)
        : len;
    if (value.text == _lastSentText &&
        start == _lastSentStart &&
        end == _lastSentEnd) {
      return;
    }
    _lastSentText = value.text;
    _lastSentStart = start;
    _lastSentEnd = end;
    channel.invokeMethod<void>('setText', {
      'text': value.text,
      'selectionStart': start,
      'selectionEnd': end,
    });
  }

  void _sendStyle() {
    _channel?.invokeMethod<void>('setStyle', _styleParams());
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldUseNative) {
      return TextField(
        key: widget.fieldKey,
        controller: widget.controller,
        minLines: 1,
        maxLines: widget.multiline ? 3 : 1,
        keyboardType: widget.noKeyboard
            ? TextInputType.none
            : (widget.multiline
                ? TextInputType.multiline
                : TextInputType.text),
        decoration: InputDecoration(
          hintText: widget.hintText,
        ),
        style: unicodeTextStyle(
          fontSize: widget.textSize,
          color: widget.textColor,
          useDeviceFont: widget.useDeviceFont,
        ),
      );
    }

    final lineHeight = widget.textSize * 1.6;
    final height = widget.multiline ? (lineHeight * 2.5 + 16) : (lineHeight + 20);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: AndroidView(
            key: widget.fieldKey,
            viewType: 'unicode_master_library/native_edit_text',
            creationParams: _creationParams(),
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _onPlatformViewCreated,
          ),
        ),
        Container(
          height: 1.5,
          width: double.infinity,
          color: widget.underlineColor,
        ),
      ],
    );
  }
}

/// Renders a single glyph preview using Android's native `TextView` (Minikin)
/// on real Android devices, matching UnicodePad's detail preview.
class NativeUnicodeGlyph extends StatefulWidget {
  const NativeUnicodeGlyph({
    required this.text,
    required this.fontSize,
    required this.color,
    this.useDeviceFont = false,
    this.useNative = true,
    super.key,
  });

  final String text;
  final double fontSize;
  final Color color;
  final bool useDeviceFont;
  final bool useNative;

  @override
  State<NativeUnicodeGlyph> createState() => _NativeUnicodeGlyphState();
}

class _NativeUnicodeGlyphState extends State<NativeUnicodeGlyph> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant NativeUnicodeGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.fontSize != widget.fontSize ||
        oldWidget.color != widget.color) {
      _channel?.invokeMethod<void>('update', _params());
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Map<String, Object?> _params() => {
        'text': widget.text,
        'fontSize': widget.fontSize,
        'color': widget.color.toARGB32(),
      };

  @override
  Widget build(BuildContext context) {
    if (!widget.useNative || !isNativeAndroidTextAvailable) {
      return FittedBox(
        child: Text(
          widget.text,
          style: unicodeTextStyle(
            color: widget.color,
            useDeviceFont: widget.useDeviceFont,
            fallback: fallbackForCluster(widget.text),
          ),
        ),
      );
    }
    return AndroidView(
      viewType: 'unicode_master_library/native_glyph_view',
      creationParams: _params(),
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: (id) {
        _channel = MethodChannel('unicode_master_library/native_glyph_view_$id');
      },
    );
  }
}

/// Multi-line capable native Android `TextView` (Minikin shaper) used in Name
/// Studio cards and detail previews so multi-script combining names do not
/// render as tofu boxes on Android.
///
/// Falls back to Flutter [Text] in widget tests or non-Android platforms.
class NativeUnicodeText extends StatefulWidget {
  const NativeUnicodeText({
    required this.text,
    required this.fontSize,
    required this.color,
    this.maxLines = 3,
    this.height = 1.5,
    this.fontWeight,
    this.textAlign = TextAlign.center,
    this.selectable = false,
    this.useNative = true,
    super.key,
  });

  final String text;
  final double fontSize;
  final Color color;
  final int maxLines;
  final double height;
  final FontWeight? fontWeight;
  final TextAlign textAlign;
  final bool selectable;
  final bool useNative;

  @override
  State<NativeUnicodeText> createState() => _NativeUnicodeTextState();
}

class _NativeUnicodeTextState extends State<NativeUnicodeText> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant NativeUnicodeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.fontSize != widget.fontSize ||
        oldWidget.color != widget.color ||
        oldWidget.maxLines != widget.maxLines ||
        oldWidget.textAlign != widget.textAlign) {
      _channel?.invokeMethod<void>('update', _params());
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  String get _alignName => switch (widget.textAlign) {
        TextAlign.start || TextAlign.left => 'start',
        TextAlign.end || TextAlign.right => 'end',
        _ => 'center',
      };

  Map<String, Object?> _params() => {
        'text': widget.text,
        'fontSize': widget.fontSize,
        'color': widget.color.toARGB32(),
        'maxLines': widget.maxLines,
        'align': _alignName,
      };

  @override
  Widget build(BuildContext context) {
    if (!widget.useNative || !isNativeAndroidTextAvailable) {
      final style = unicodeTextStyle(
        fontSize: widget.fontSize,
        height: widget.height,
        color: widget.color,
        fontWeight: widget.fontWeight,
      );
      if (widget.selectable) {
        return SelectableText(
          widget.text,
          textAlign: widget.textAlign,
          maxLines: widget.maxLines,
          style: style,
        );
      }
      return Text(
        widget.text,
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.hasBoundedWidth && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 320.0;
        final approxCharsPerLine =
            (maxWidth / (widget.fontSize * 0.72)).clamp(8, 60);
        final estLines = (widget.text.characters.length / approxCharsPerLine)
            .ceil()
            .clamp(1, widget.maxLines);
        final boxHeight = estLines * widget.fontSize * 1.75 + 10;
        return SizedBox(
          width: double.infinity,
          height: boxHeight,
          child: AndroidView(
            viewType: 'unicode_master_library/native_glyph_view',
            creationParams: _params(),
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: (id) {
              _channel = MethodChannel(
                'unicode_master_library/native_glyph_view_$id',
              );
            },
          ),
        );
      },
    );
  }
}
