package __PACKAGE__

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val registry = flutterEngine.platformViewsController.registry
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        registry.registerViewFactory(
            "unicode_master_library/native_edit_text",
            NativeUnicodeEditTextFactory(messenger),
        )
        registry.registerViewFactory(
            "unicode_master_library/native_glyph_view",
            NativeUnicodeGlyphFactory(messenger),
        )
    }
}
