import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class CustomButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final double scale;
  final bool isMobile;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? iconColor;
  final double? fontSize;
  final double? iconSize;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool isIconButton;

  const CustomButton({
    Key? key,
    required this.label,
    this.icon,
    required this.onPressed,
    required this.scale,
    required this.isMobile,
    this.backgroundColor,
    this.textColor,
    this.iconColor,
    this.fontSize,
    this.iconSize,
    this.padding,
    this.borderRadius,
    this.isIconButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;
    final defaultPadding = isMobile
        ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
        : EdgeInsets.symmetric(
            vertical: 20 * effectiveScale,
            horizontal: 16 * effectiveScale,
          );

    if (isIconButton && icon != null) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        label: Text(
          label,
          style: TextStyle(
            fontSize: fontSize ?? (isMobile ? 12 : 12 * effectiveScale),
            color: textColor ?? Colors.white,
          ),
        ),
        icon: FaIcon(
          icon,
          size: iconSize ?? (isMobile ? 12 : 12 * effectiveScale),
          color: iconColor ?? Colors.white,
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Color(0xffF799BB),
          padding: padding ?? defaultPadding,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(5),
          ),
        ),
      );
    } else {
      return ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Color(0xffF799BB),
          padding: padding ?? defaultPadding,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: fontSize ?? (isMobile ? 12 : 12 * effectiveScale),
            color: textColor ?? Colors.white,
          ),
        ),
      );
    }
  }
}