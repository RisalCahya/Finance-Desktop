import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class AppSidebar extends StatelessWidget {
  final int selectedIndex;
  final List<String> menuItems;
  final List<IconData> menuIcons;
  final ValueChanged<int> onItemSelected;

  const AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.menuItems,
    required this.menuIcons,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 225,
      color: AppTheme.sidebarColor,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.blur_on_rounded,
                  color: AppTheme.accentColor, size: 30),
              SizedBox(width: 10),
              Text(
                'MY SPACE',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 45),
          const Text(
            'WORKSPACE',
            style: TextStyle(
              color: AppTheme.mutedColor,
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),
          ...List.generate(menuItems.length, (index) {
            final isSelected = selectedIndex == index;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onItemSelected(index),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.accentColor.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        menuIcons[index],
                        size: 19,
                        color: isSelected
                            ? AppTheme.accentColor
                            : AppTheme.mutedColor,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        menuItems[index],
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppTheme.mutedColor,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          const Divider(color: Color(0xFF303748)),
          const Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFF34415F),
                child: Icon(Icons.person, color: Colors.white, size: 19),
              ),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('My Profile',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('Personal Workspace',
                      style: TextStyle(color: AppTheme.mutedColor, fontSize: 10)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
