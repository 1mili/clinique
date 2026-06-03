import 'package:flutter/material.dart';
import '../config.dart';

class SpecialtyList extends StatelessWidget {
  const SpecialtyList({super.key});

  static final _specialties = [
    {'icon': Icons.psychology_rounded, 'name': 'Neurologist', 'selected': true},
    {'icon': Icons.favorite_rounded, 'name': 'Cardiologist', 'selected': false},
    {'icon': Icons.smoking_rooms_rounded, 'name': 'Dentist', 'selected': false},
    {'icon': Icons.visibility_rounded, 'name': 'Ophthalmologist', 'selected': false},
    {'icon': Icons.air_rounded, 'name': 'Pulmonologist', 'selected': false},
    {'icon': Icons.child_care_rounded, 'name': 'Pediatrician', 'selected': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Doctor Specialty',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppConfig.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: AppConfig.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: _specialties.length,
            separatorBuilder: (_, any) => const SizedBox(width: 20),
            itemBuilder: (context, index) {
              final s = _specialties[index];
              final selected = s['selected'] as bool;
              final icon = s['icon'] as IconData;
              final name = s['name'] as String;
              return Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              colors: [
                                AppConfig.primaryGradientStart,
                                AppConfig.primaryGradientEnd,
                              ],
                            )
                          : null,
                      color: selected ? null : Theme.of(context).colorScheme.surface,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: selected
                          ? Colors.white
                          : AppConfig.textSecondary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? AppConfig.primaryColor
                          : AppConfig.textSecondary,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
