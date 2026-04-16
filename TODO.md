# QR Code Generator Fix - Implementation Plan

## Steps to Complete:

1. **[x] Update pubspec.yaml**: Add `image_gallery_saver: ^2.0.3` under dependencies.

2. **[x] Run `flutter pub get`** to install new dependency.

3. **[ ] Refactor lib/main.dart**:
   - Add state variables: `File? _centerImageFile; bool _showCenterImage = true;` 
   - Implement `_pickCenterImage()` using file_picker.
   - Fix structural issues: Remove broken inner definitions from `_capturePng()`, restructure `build()` method.

4. **[ ] Implement _saveQrAsImage(String format)**:
   - Permission request.
   - QR capture via _qrKey.
   - PNG/JPG conversion.
   - Gallery save + feedback.

5. **[ ] Implement _saveQrAsPdf()**:
   - Capture QR PNG.
   - PDF generation with pw.
   - Save to docs dir.

6. **[ ] Integrate center image**:
   - UI controls in preview (Switch, button).
   - Conditional PrettyQrDecorationImage.

7. **[ ] Test all features**: Run app, verify downloads, no compile errors.

8. **[ ] Complete**: Mark all done, attempt_completion.

*Progress will be updated after each major step.*

