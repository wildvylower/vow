import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class searchBar extends StatefulWidget {
  final double scaleFactor;
  final double? width;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final String hintText;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;

  const searchBar({
    super.key,
    this.scaleFactor = 1.0,
    this.width,
    this.margin,
    this.backgroundColor,
    this.hintText = 'Search...',
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<searchBar> createState() => _searchBarState();
}

class _searchBarState extends State<searchBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final sf = widget.scaleFactor;

    return Container(
      width: widget.width,
      margin: widget.margin,
      padding: EdgeInsets.symmetric(horizontal: 12 * sf, vertical: 12 * sf),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Color(0xffBCBCCB), width: 1),
        
      ),
      child: TextField(
              controller: _controller,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: TextStyle(fontSize: 13 * sf),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: TextStyle(color: Colors.grey, fontSize: 12 * sf),
                border: InputBorder.none,
                isDense: true,
              ),
            ),

    );
  }
}
