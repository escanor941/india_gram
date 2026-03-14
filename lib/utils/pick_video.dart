import 'package:image_picker/image_picker.dart';

/// 🎬 PICK VIDEO FROM CAMERA OR GALLERY
Future<XFile?> pickVideo(ImageSource source) async {
  final picker = ImagePicker();
  return await picker.pickVideo(
    source: source,
    maxDuration: const Duration(seconds: 60),
  );
}
