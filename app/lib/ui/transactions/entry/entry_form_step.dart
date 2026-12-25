import 'dart:typed_data';

sealed class EntryFormStep;

class EntryDismissRequested extends EntryFormStep;

sealed class EntryRouteStep extends EntryFormStep;

class PickSourceRequested extends EntryRouteStep;

class PickDestinationRequested extends EntryRouteStep;

class PickCategoryRequested extends EntryRouteStep;

class PickRecurrenceRequested extends EntryRouteStep;

class PickDateRequested extends EntryRouteStep;

class PickEndDateRequested extends EntryRouteStep;

class PickEndsRequested extends EntryRouteStep;

class PickReceiptRequested extends EntryRouteStep;

class DocumentCropRequested extends EntryRouteStep {
  new(this.imageBytes);

  final Uint8List imageBytes;
}
