part of '../web_list_scaffold.dart';

class _ListToolbar extends StatefulWidget {
  final WebListScaffold config;
  const _ListToolbar({required this.config});
  @override
  State<_ListToolbar> createState() => _ListToolbarState();
}

class _ListToolbarState extends State<_ListToolbar> {
  bool expanded = false;
  late final query = TextEditingController(text: widget.config.searchValue ?? '');
  @override
  void didUpdateWidget(covariant _ListToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.config.searchValue;
    if (value != null && query.text != value) {
      query.value = TextEditingValue(text: value, selection: TextSelection.collapsed(offset: value.length));
    }
  }
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final c = widget.config;
        final compact = box.maxWidth < 720;
        final inline = box.maxWidth >= (c.compactToolbar ? 1200 : 1160);
        final actions = Row(mainAxisSize: MainAxisSize.min, children: [
          if (c.showDeleteButton) ...[
            WebCommonButton.pill(
                text: '삭제', onPressed: c.onDeleteTap, type: WebButtonType.delete, minWidth: 54, radius: c.compactToolbar ? 5 : 999),
            const SizedBox(width: 6)
          ],
          SizedBox(width: 66, height: 30, child: _LimitDropdown(value: c.limit, onChanged: c.onLimitChanged)),
          if (compact && c.filters != null)
            TextButton.icon(
                onPressed: () => setState(() => expanded = !expanded),
                icon: Icon(expanded ? Icons.expand_less : Icons.tune, size: 16),
                label: Text(expanded ? '접기' : '필터'))
        ]);
        final search = Row(children: [
          Expanded(
              child: SizedBox(
                  height: c.compactToolbar ? 28 : 34,
                  child: TextField(
                      controller: query,
                      onChanged: c.onSearchChanged,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                          hintText: c.searchHint,
                          filled: true,
                          fillColor: const Color(0xfff5f8f7),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: c.compactToolbar ? 5 : 9),
                          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Colors.black54),
                          prefixIconConstraints: const BoxConstraints(minWidth: 34),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(9),
                              borderSide: const BorderSide(color: Color(0xffdde5e3))),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(9),
                              borderSide: const BorderSide(color: Color(0xff35685f))))))),
          if (c.showRegisterButton) ...[
            const SizedBox(width: 8),
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: c.compactToolbar ? const Color(0xff285b51) : const Color(0xff35685f),
                    foregroundColor: Colors.white,
                    minimumSize: Size(72, c.compactToolbar ? 28 : 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(c.compactToolbar ? 5 : 9))),
                onPressed: c.onRegisterTap,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('등록', style: TextStyle(fontSize: 13)))
          ]
        ]);
        return Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: c.compactToolbar ? 5 : 7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: c.compactToolbar ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
                actions,
                const SizedBox(width: 8),
                Expanded(child: inline ? (c.compactToolbar ? Align(alignment: Alignment.centerLeft, child: c.filters) : Center(child: c.filters)) : const SizedBox.shrink()),
                if (!compact) SizedBox(width: c.compactToolbar ? (c.showRegisterButton ? 230 : 150) : 284, child: search)
              ]),
              if (compact) search,
              if (!inline && (!compact || expanded) && c.filters != null)
                Padding(padding: const EdgeInsets.only(top: 4), child: c.filters),
              if (c.secondaryFilters != null && (!compact || expanded))
                Padding(padding: const EdgeInsets.only(top: 4), child: c.secondaryFilters)
            ]));
      });
}
