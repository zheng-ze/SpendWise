import 'dart:typed_data';

// MARK: - EntryFormStep
sealed class EntryFormStep {}

class PickSourceRequested extends EntryFormStep {}

class PickDestinationRequested extends EntryFormStep {}

class PickCategoryRequested extends EntryFormStep {}

class PickRecurrenceRequested extends EntryFormStep {}

class PickDateRequested extends EntryFormStep {}

class PickEndDateRequested extends EntryFormStep {}

class PickEndsRequested extends EntryFormStep {}

class PickReceiptRequested extends EntryFormStep {}

class DocumentCropRequested extends EntryFormStep {
  DocumentCropRequested(this.imageBytes);

  final Uint8List imageBytes;
}
