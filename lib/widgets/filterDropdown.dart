import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class FilterDropdown<T> extends StatelessWidget {
  final T selectedValue;
  final List<FilterOption<T>> options;
  final Function(T) onChanged;
  final double scale;
  final bool isMobile;
  final String Function(T) getDisplayText;

  const FilterDropdown({
    Key? key,
    required this.selectedValue,
    required this.options,
    required this.onChanged,
    required this.scale,
    required this.isMobile,
    required this.getDisplayText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return PopupMenuButton<T>(
      color: Colors.white,
      shadowColor: Colors.grey,
      offset: Offset(0, 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      itemBuilder: (context) => options
          .map((option) => _buildFilterMenuItem(option, context))
          .toList(),
      child: Container(
        constraints: BoxConstraints(maxWidth: 300),
        padding: EdgeInsets.symmetric(
          horizontal: 12 * effectiveScale,
          vertical: 12 * effectiveScale,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: Color(0xffBCBCCB), width: 1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              FontAwesomeIcons.filter,
              size: isMobile ? 14 : 14 * effectiveScale,
              color: Color(0xff917492),
            ),
            SizedBox(width: 8 * effectiveScale),
            Flexible(
              child: Text(
                getDisplayText(selectedValue),
                style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 14 : 14 * effectiveScale,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<T> _buildFilterMenuItem(
      FilterOption<T> option, BuildContext context) {
    return PopupMenuItem<T>(
      enabled: false,
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        title: Text(
          option.label,
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 14,
          ),
        ),
        value: selectedValue == option.value,
        onChanged: (isChecked) {
          onChanged(option.value);
          Navigator.pop(context);
        },
      ),
    );
  }
}

class FilterOption<T> {
  final String label;
  final T value;

  const FilterOption({
    required this.label,
    required this.value,
  });
}