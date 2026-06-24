import 'package:flutter/material.dart';
import 'travel_dialog.dart';

Future<void> showTabletTravelDialog({
  required BuildContext         context,
  required TravelSubmitCallback onSubmit,
  required DateTime             date,
  String                        agentName = '',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Travel Information',
    barrierColor: Colors.black.withOpacity(0.50),
    transitionDuration: const Duration(milliseconds: 260),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, _, __) => Center(
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, minWidth: 360),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 32,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: TravelFormContent(
                onSubmit:  onSubmit,
                date:      date,
                agentName: agentName,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
