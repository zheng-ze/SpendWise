import 'dart:typed_data';

import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/transactions/document_crop/document_crop_screen.dart';

class DocumentCropRoute extends AppPageRoute<Uint8List> {
  DocumentCropRoute({required Uint8List imageBytes})
    : super(builder: (_) => DocumentCropScreen(imageBytes: imageBytes));
}
