import 'package:flutter/material.dart';

class ProjectHeaderCard extends StatelessWidget {
  final String statusText;
  final String projectName;
  final VoidCallback onEdit;

  const ProjectHeaderCard({
    super.key,
    required this.statusText,
    required this.projectName,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                projectName,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
              ),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              elevation: 0,
              side: const BorderSide(color: Colors.black26),
            ),
            onPressed: onEdit,
            child: const Text('수정'),
          ),
        ],
      ),
    );
  }
}
