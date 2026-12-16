import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class PickerOption {
  final String id;
  final String label;
  final String? sublabel;
  final Map<String, dynamic> raw;

  const PickerOption({
    required this.id,
    required this.label,
    this.sublabel,
    this.raw = const {},
  });
}

class AsyncPickerField extends StatelessWidget {
  final String label;
  final String? valueId;
  final String? valueLabel;
  final String placeholder;
  final Future<List<PickerOption>> Function(String query) fetchOptions;
  final ValueChanged<PickerOption> onSelected;
  final String? quickCreateLabel;
  final Future<PickerOption?> Function()? onQuickCreate;
  final String? Function(String?)? validator;
  final bool enabled;

  const AsyncPickerField({
    super.key,
    required this.label,
    required this.valueId,
    required this.valueLabel,
    required this.fetchOptions,
    required this.onSelected,
    this.placeholder = 'Tap to select…',
    this.quickCreateLabel,
    this.onQuickCreate,
    this.validator,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      readOnly: true,
      enabled: enabled,
      controller: TextEditingController(text: valueLabel ?? ''),
      decoration: InputDecoration(
        labelText: label,
        hintText: placeholder,
        suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
      ),
      validator: validator ??
          (_) => (valueId == null || valueId!.isEmpty) ? '$label is required.' : null,
      onTap: !enabled
          ? null
          : () async {
              final picked = await showModalBottomSheet<PickerOption>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) => _PickerBottomSheet(
                  title: label,
                  fetchOptions: fetchOptions,
                  selectedId: valueId,
                  quickCreateLabel: quickCreateLabel,
                  onQuickCreate: onQuickCreate,
                ),
              );
              if (picked != null) {
                onSelected(picked);
              }
            },
    );
  }
}

class _PickerBottomSheet extends StatefulWidget {
  final String title;
  final Future<List<PickerOption>> Function(String query) fetchOptions;
  final String? selectedId;
  final String? quickCreateLabel;
  final Future<PickerOption?> Function()? onQuickCreate;

  const _PickerBottomSheet({
    required this.title,
    required this.fetchOptions,
    this.selectedId,
    this.quickCreateLabel,
    this.onQuickCreate,
  });

  @override
  State<_PickerBottomSheet> createState() => _PickerBottomSheetState();
}

class _PickerBottomSheetState extends State<_PickerBottomSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<PickerOption> _options = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.fetchOptions(query);
      if (!mounted) return;
      setState(() {
        _options = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (ctx, scrollController) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.onQuickCreate != null && widget.quickCreateLabel != null)
                  TextButton.icon(
                    onPressed: () async {
                      final created = await widget.onQuickCreate!();
                      if (created != null && ctx.mounted) {
                        Navigator.pop(ctx, created);
                      }
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: Text(widget.quickCreateLabel!),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              autofocus: false,
              decoration: const InputDecoration(
                hintText: 'Search…',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (q) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 280), () => _load(q));
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.rose600),
                          ),
                        ),
                      )
                    : _options.isEmpty
                        ? const Center(
                            child: Text(
                              'No matching records found.',
                              style: TextStyle(color: AppColors.ink500),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: _options.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final opt = _options[i];
                              final selected = opt.id == widget.selectedId;
                              return ListTile(
                                selected: selected,
                                selectedTileColor: AppColors.primarySoft,
                                title: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontWeight:
                                        selected ? FontWeight.w700 : FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: opt.sublabel != null
                                    ? Text(
                                        opt.sublabel!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.ink500,
                                        ),
                                      )
                                    : null,
                                trailing: selected
                                    ? const Icon(
                                        Icons.check_circle,
                                        color: AppColors.primary,
                                      )
                                    : null,
                                onTap: () => Navigator.pop(ctx, opt),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
