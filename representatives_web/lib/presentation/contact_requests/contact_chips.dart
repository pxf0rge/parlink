import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/models/rep_contact_request.dart';

ChipColors contactStatusColors(ContactActionStatus status) {
  return switch (status) {
    ContactActionStatus.pending => ChipColors.amber,
    ContactActionStatus.accepted => ChipColors.green,
    ContactActionStatus.needsInfo => ChipColors.purple,
    ContactActionStatus.rejected => ChipColors.red,
    ContactActionStatus.scheduled => ChipColors.primary,
  };
}

ChipColors contactPriorityColors(ContactPriority priority) {
  return switch (priority) {
    ContactPriority.normal => ChipColors.neutral,
    ContactPriority.important => ChipColors.amber,
    ContactPriority.urgent => ChipColors.red,
  };
}
