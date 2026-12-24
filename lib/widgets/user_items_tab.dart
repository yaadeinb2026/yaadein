import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_item.dart';
import '../providers/auth_provider.dart';
import '../services/user_item_service.dart';

class UserItemsTab extends StatefulWidget {
  UserItemsTab({
    super.key,
    required this.category,
    UserItemService? service,
  }) : service = service ?? UserItemService();

  final UserItemCategory category;
  final UserItemService service;

  @override
  State<UserItemsTab> createState() => _UserItemsTabState();
}

class _UserItemsTabState extends State<UserItemsTab> {
  final _formKey = GlobalKey<FormState>();
  final _itemController = TextEditingController();
  List<UserItem> _items = const [];
  UserItem? _editingItem;
  bool _showForm = false;
  bool _loading = true;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final uid = context.read<AuthProvider>().user?.id;
    if (uid == null) {
      setState(() {
        _loading = false;
        _errorMessage = 'Please sign in to view your items.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final items = await widget.service.loadItems(
        uid: uid,
        category: widget.category,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _startAdd() {
    _editingItem = null;
    _itemController.clear();
    setState(() {
      _errorMessage = null;
      _showForm = true;
    });
  }

  void _startEdit(UserItem item) {
    _editingItem = item;
    _itemController.text = item.item;
    setState(() {
      _errorMessage = null;
      _showForm = true;
    });
  }

  Future<void> _saveItem() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uid = context.read<AuthProvider>().user?.id;
    if (uid == null) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await widget.service.saveItem(
        uid: uid,
        category: widget.category,
        item: _itemController.text,
        itemId: _editingItem?.id,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _showForm = false;
        _editingItem = null;
      });
      await _loadItems();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _cancelForm() {
    if (_saving) return;
    setState(() {
      _showForm = false;
      _editingItem = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showForm) return _buildForm(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadItems,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _startAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add row'),
          ),
        ),
        const SizedBox(height: 12),
        if (_items.isEmpty)
          const Expanded(
            child: Center(child: Text('No items yet. Add a row to get started.')),
          )
        else
          Expanded(
            child: SingleChildScrollView(
              child: DataTable(
                showCheckboxColumn: false,
                columns: const [DataColumn(label: Text('Item'))],
                rows: _items
                    .map(
                      (item) => DataRow(
                        cells: [
                          DataCell(
                            Text(item.item),
                            showEditIcon: true,
                            onTap: () => _startEdit(item),
                          ),
                        ],
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final editing = _editingItem != null;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back to ${widget.category.label}',
              onPressed: _saving ? null : _cancelForm,
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(
                '${editing ? 'Edit' : 'Add'} ${widget.category.label} item',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _itemController,
            autofocus: true,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _saveItem(),
            decoration: const InputDecoration(
              labelText: 'Item',
              border: OutlineInputBorder(),
              hintText: 'Enter an item',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Item is required'
                : null,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _saving ? null : _saveItem,
          icon: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

