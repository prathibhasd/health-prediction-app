import 'package:flutter/material.dart';
import 'travel_dialog.dart';

Future<void> showMobileTravelDialog({
  required BuildContext         context,
  required TravelSubmitCallback onSubmit,
  required DateTime             date,
  String                        agentName = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.45),
    useRootNavigator: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 24,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: TravelFormContent(
            onSubmit:       onSubmit,
            date:           date,
            agentName:      agentName,
            showDragHandle: true,
          ),
        ),
      ),
    ),
  );
}
