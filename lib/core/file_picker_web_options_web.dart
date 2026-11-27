import 'package:file_picker/file_picker.dart';
import 'package:file_picker_web/file_picker_web.dart';

WebOptions createFilePickerWebOptions() {
  // ignore: deprecated_member_use
  return const FilePickerWebOptions(withData: false);
}
