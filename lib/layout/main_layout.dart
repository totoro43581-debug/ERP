import 'package:material_ui/material_ui.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({
    super.key,
    required this.name,
    required this.logout,
    required this.reception,
  });
  final String name;
  final VoidCallback? logout;
  final WidgetBuilder reception;

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  static const menus = ['접수', '상담', '견적', '프로젝트', '통합일정', '업무일지', '통계', '관리'];
  int selected = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: const Color(0xff302e34),
      foregroundColor: Colors.white,
      title: const Text('HOHO ERP'),
      actions: [
        Text(widget.name),
        IconButton(
          tooltip: '로그아웃',
          onPressed: widget.logout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < menus.length; i++)
                TextButton(
                  onPressed: () => setState(() => selected = i),
                  style: TextButton.styleFrom(
                    foregroundColor: selected == i
                        ? Colors.green.shade800
                        : Colors.grey.shade700,
                    backgroundColor: selected == i
                        ? Colors.green.shade50
                        : null,
                  ),
                  child: Text(menus[i]),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: selected == 0
              ? widget.reception(context)
              : Center(child: Text('${menus[selected]} · 준비 중')),
        ),
      ],
    ),
  );
}
