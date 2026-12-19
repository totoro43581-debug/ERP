part of '../home_screen_web.dart';

class _WebTopBar extends StatelessWidget {
  final String title;
  final String userName;
  final bool isAdmin;
  final Future<void> Function() onHolidaySync;
  final VoidCallback onOpenUsers;
  final VoidCallback onOpenRecycleBin;
  final Future<void> Function() onLogout;

  const _WebTopBar({
    required this.title,
    required this.userName,
    required this.isAdmin,
    required this.onHolidaySync,
    required this.onOpenUsers,
    required this.onOpenRecycleBin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      color: const Color(0xFF000000),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                const Text(
                  '버전 0.1',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)),
                  child: Text(userName, style: const TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onSelected: (value) async {
                    if (value == 10) {
                      await onHolidaySync();
                      return;
                    }

                    if (value == 1) {
                      onOpenUsers();
                    } else if (value == 2) {
                      onOpenRecycleBin();
                    } else if (value == 3) {
                      await onLogout();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 1, child: Text('사용자')),
                    const PopupMenuItem(value: 2, child: Text('휴지통')),
                    if (isAdmin) ...[
                      const PopupMenuItem(value: 10, child: Text('공휴일 동기화')),
                    ],
                    const PopupMenuItem(value: 3, child: Text('로그아웃')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
