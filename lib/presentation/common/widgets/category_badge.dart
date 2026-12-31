import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/pressable.dart';

/// Color & icon styling for Sri Lankan bank offer categories (parity with web).
class CategoryStyle {
  const CategoryStyle({
    required this.icon,
    required this.color,
    required this.softBg,
  });

  final IconData icon;
  final Color color;
  final Color softBg;
}

CategoryStyle categoryStyleFor(String category, {bool isDark = false}) {
  final c = category.toLowerCase();
  if (RegExp(r'dining|food|restaurant|cafe|coffee|bakery|eat|buffet').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.restaurant_rounded,
      color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      softBg: isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
    );
  }
  if (RegExp(r'shop|fashion|cloth|apparel|retail|lifestyle|footwear').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.shopping_bag_rounded,
      color: isDark ? const Color(0xFFFB7185) : const Color(0xFFC8102E),
      softBg: isDark ? const Color(0xFF4C0519) : const Color(0xFFFFF1F2),
    );
  }
  if (RegExp(r'travel|flight|airline|tour|holiday|transport').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.flight_rounded,
      color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      softBg: isDark ? const Color(0xFF0C4A6E) : const Color(0xFFF0F9FF),
    );
  }
  if (RegExp(r'hotel|resort|stay|villa|leisure|hospitality').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.hotel_rounded,
      color: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
      softBg: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF),
    );
  }
  if (RegExp(r'supermarket|grocer|mart|fresh|provision').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.shopping_cart_rounded,
      color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
      softBg: isDark ? const Color(0xFF14532D) : const Color(0xFFF0FDF4),
    );
  }
  if (RegExp(r'fuel|petrol|auto|vehicle|car|motor|tyre').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.local_gas_station_rounded,
      color: isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
      softBg: isDark ? const Color(0xFF431407) : const Color(0xFFFFF7ED),
    );
  }
  if (RegExp(r'cashback|reward|point|installment|bill|insurance').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.percent_rounded,
      color: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      softBg: isDark ? const Color(0xFF2E1065) : const Color(0xFFF5F3FF),
    );
  }
  if (RegExp(r'health|hospital|pharmacy|medical|wellness|spa|beauty|salon').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.favorite_rounded,
      color: isDark ? const Color(0xFFF472B6) : const Color(0xFFDB2777),
      softBg: isDark ? const Color(0xFF500724) : const Color(0xFFFDF2F8),
    );
  }
  if (RegExp(r'electronic|tech|mobile|phone|computer|laptop|appliance').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.devices_rounded,
      color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      softBg: isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF),
    );
  }
  if (RegExp(r'online|e-?commerce|digital|delivery').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.language_rounded,
      color: isDark ? const Color(0xFF22D3EE) : const Color(0xFF0891B2),
      softBg: isDark ? const Color(0xFF083344) : const Color(0xFFECFEFF),
    );
  }
  if (RegExp(r'home|furniture|living|decor|hardware').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.home_rounded,
      color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      softBg: isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB),
    );
  }
  if (RegExp(r'jewel|gem|watch|gold|luxury').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.diamond_rounded,
      color: isDark ? const Color(0xFFFACC15) : const Color(0xFFCA8A04),
      softBg: isDark ? const Color(0xFF422006) : const Color(0xFFFEFCE8),
    );
  }
  if (RegExp(r'education|book|stationery|school|course').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.school_rounded,
      color: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488),
      softBg: isDark ? const Color(0xFF042F2E) : const Color(0xFFF0FDFA),
    );
  }
  if (RegExp(r'entertainment|cinema|movie|sport|gym|fitness|event').hasMatch(c)) {
    return CategoryStyle(
      icon: Icons.confirmation_number_rounded,
      color: isDark ? const Color(0xFFE879F9) : const Color(0xFFC026D3),
      softBg: isDark ? const Color(0xFF4A044E) : const Color(0xFFFDF4FF),
    );
  }
  return CategoryStyle(
    icon: Icons.local_offer_rounded,
    color: AppColors.brandRed,
    softBg: isDark ? const Color(0xFF2B1117) : AppColors.brandRedSoft,
  );
}

/// Circular colorful category badge used on the Home screen.
class CategoryBadgeTile extends StatelessWidget {
  const CategoryBadgeTile({
    super.key,
    required this.label,
    required this.onTap,
    this.iconOverride,
    this.isAll = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? iconOverride;
  final bool isAll;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = categoryStyleFor(label, isDark: isDark);
    final bg =
        isAll
            ? (isDark ? AppColors.dSurface : AppColors.lSurface)
            : style.softBg;
    final fg =
        isAll
            ? (isDark ? AppColors.dTextPrimary : AppColors.lTextPrimary)
            : style.color;
    final borderColor = isDark ? AppColors.dBorder : AppColors.lBorder;

    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(Radii.lg),
                border: Border.all(
                  color: isAll ? borderColor : fg.withValues(alpha: 0.22),
                  width: 1,
                ),
                boxShadow: isDark ? null : AppColors.cardShadow,
              ),
              child: Icon(
                iconOverride ?? (isAll ? Icons.apps_rounded : style.icon),
                color: fg,
                size: 24,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.dTextPrimary : AppColors.lTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
