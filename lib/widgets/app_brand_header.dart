import 'package:material_ui/material_ui.dart';

import '../utils/app_colors.dart';

class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 36.0 : 52.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(compact ? 10 : 16),
          child: Image.asset(
            'assets/images/logo_sehatku_harian.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
        SizedBox(width: compact ? 10 : 12),
        Text(
          'SehatKu Harian',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: compact ? 17 : 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
