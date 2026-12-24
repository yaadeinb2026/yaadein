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
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _symptomController = TextEditingController();
  final _ageController = TextEditingController();
  final _patientController = TextEditingController();
  final _medicineController = TextEditingController();
  final _quantityController = TextEditingController();
  final _recommendedByController = TextEditingController();
  DateTime? _reminderAt;
  String _reminderFrequency = '';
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
    _descriptionController.dispose();
    _locationController.dispose();
    _symptomController.dispose();
    _ageController.dispose();
    _patientController.dispose();
    _medicineController.dispose();
    _quantityController.dispose();
    _recommendedByController.dispose();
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
    for (final controller in _controllers) {
      controller.clear();
    }
    _reminderAt = null;
    _reminderFrequency = '';
    setState(() {
      _errorMessage = null;
      _showForm = true;
    });
  }

  void _startEdit(UserItem item) {
    _editingItem = item;
    _itemController.text = item.item;
    _descriptionController.text = item.description;
    _locationController.text = item.locationDetails;
    _symptomController.text = item.symptomDetail.isEmpty ? item.item : item.symptomDetail;
    _ageController.text = item.age?.toString() ?? '';
    _patientController.text = item.patient;
    _medicineController.text = item.medicine;
    _quantityController.text = item.quantity?.toString() ?? '';
    _recommendedByController.text = item.recommendedBy;
    _reminderAt = item.reminderAt;
    _reminderFrequency = item.reminderFrequency;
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
        item: widget.category == UserItemCategory.health
            ? _symptomController.text
            : _itemController.text,
        itemId: _editingItem?.id,
        description: _descriptionController.text,
        locationDetails: _locationController.text,
        reminderAt: _reminderAt,
        reminderFrequency: _reminderFrequency,
        symptomDetail: _symptomController.text,
        age: int.tryParse(_ageController.text.trim()),
        patient: _patientController.text,
        medicine: _medicineController.text,
        quantity: num.tryParse(_quantityController.text.trim()),
        recommendedBy: _recommendedByController.text,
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

    final columns = _tableColumns;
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
               child: SingleChildScrollView(
                 scrollDirection: Axis.horizontal,
                 child: DataTable(
                   showCheckboxColumn: false,
                   columns: columns
                       .map((column) => DataColumn(label: Text(column.$1)))
                       .toList(growable: false),
                   rows: _items.map((item) {
                     final values = columns.map((column) => column.$2(item)).toList();
                     return DataRow(
                       cells: values
                           .asMap()
                           .entries
                           .map((entry) => DataCell(
                                 _tableCell(entry.value),
                                 showEditIcon: entry.key == 0,
                                 onTap: () => _startEdit(item),
                               ))
                           .toList(growable: false),
                     );
                   }).toList(growable: false),
                 ),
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
           child: Column(
             children: widget.category == UserItemCategory.lostAndFound
                 ? [
                     _textField(_itemController, 'Item', required: true, autofocus: true),
                     const SizedBox(height: 12),
                     _textField(_descriptionController, 'Description', multiline: true),
                     const SizedBox(height: 12),
                     _textField(_locationController, 'Location Details', multiline: true),
                     const SizedBox(height: 12),
                     _buildReminderFields(context),
                   ]
                 : [
                     _textField(_symptomController, 'Symptom Detail', required: true, multiline: true, autofocus: true),
                     const SizedBox(height: 12),
                     _textField(_ageController, 'Age', keyboardType: TextInputType.number, numericValidator: true, integerValidator: true),
                     const SizedBox(height: 12),
                     _textField(_patientController, 'Patient'),
                     const SizedBox(height: 12),
                     _textField(_medicineController, 'Medicine'),
                     const SizedBox(height: 12),
                     _textField(_quantityController, 'Quantity', keyboardType: const TextInputType.numberWithOptions(decimal: true), numericValidator: true),
                     const SizedBox(height: 12),
                     _textField(_recommendedByController, 'Recommended By'),
                   ],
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

  List<TextEditingController> get _controllers => [
        _itemController,
        _descriptionController,
        _locationController,
        _symptomController,
        _ageController,
        _patientController,
        _medicineController,
        _quantityController,
        _recommendedByController,
      ];

  List<(String, String Function(UserItem))> get _tableColumns =>
      widget.category == UserItemCategory.lostAndFound
          ? [
              ('Item', (row) => row.item),
              ('Description', (row) => row.description),
              ('Location Details', (row) => row.locationDetails),
              ('Reminder (Date/Time/Frequency)', _reminderLabel),
            ]
          : [
              ('Symptom Detail', (row) => row.symptomDetail.isEmpty ? row.item : row.symptomDetail),
              ('Age', (row) => row.age?.toString() ?? ''),
              ('Patient', (row) => row.patient),
              ('Medicine', (row) => row.medicine),
              ('Quantity', (row) => row.quantity?.toString() ?? ''),
              ('Recommended By', (row) => row.recommendedBy),
            ];

  String _reminderLabel(UserItem row) {
    final parts = <String>[];
    if (row.reminderAt != null) {
      final date = row.reminderAt!.toLocal();
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      parts.add('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} $hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}');
    }
    if (row.reminderFrequency.isNotEmpty) parts.add(row.reminderFrequency);
    return parts.join(' · ');
  }

  Widget _tableCell(String value) => Tooltip(
        message: value,
        child: SizedBox(
          width: 170,
          child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      );

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool multiline = false,
    bool autofocus = false,
    TextInputType? keyboardType,
    bool numericValidator = false,
    bool integerValidator = false,
  }) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        enabled: !_saving,
        keyboardType: keyboardType ?? (multiline ? TextInputType.multiline : TextInputType.text),
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 5 : 1,
        textInputAction: multiline ? TextInputAction.newline : TextInputAction.next,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return '$label is required';
          if (numericValidator && text.isNotEmpty && num.tryParse(text) == null) {
            return '$label must be a number';
          }
          if (integerValidator && text.isNotEmpty && int.tryParse(text) == null) {
            return '$label must be a whole number';
          }
          final number = num.tryParse(text);
          if (numericValidator && number != null && number < 0) {
            return '$label cannot be negative';
          }
          return null;
        },
      );

  Widget _buildReminderFields(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Reminder (Date/Time/Frequency)', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _chooseReminderDate(context),
                icon: const Icon(Icons.calendar_today),
                label: Text(_reminderAt == null
                    ? 'Choose date'
                    : '${_reminderAt!.year}-${_reminderAt!.month.toString().padLeft(2, '0')}-${_reminderAt!.day.toString().padLeft(2, '0')}'),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _chooseReminderTime(context),
                icon: const Icon(Icons.access_time),
                label: Text(_reminderAt == null
                    ? 'Choose time'
                    : TimeOfDay.fromDateTime(_reminderAt!).format(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _reminderFrequency.isEmpty ? null : _reminderFrequency,
            decoration: const InputDecoration(labelText: 'Frequency', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'Once', child: Text('Once')),
              DropdownMenuItem(value: 'Daily', child: Text('Daily')),
              DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
              DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
            ],
            onChanged: _saving ? null : (value) => setState(() => _reminderFrequency = value ?? ''),
          ),
        ],
      );

  Future<void> _chooseReminderDate(BuildContext context) async {
    final now = DateTime.now();
    final initial = _reminderAt ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 20),
      lastDate: DateTime(now.year + 20),
    );
    if (picked == null || !mounted) return;
    setState(() => _reminderAt = DateTime(
      picked.year,
      picked.month,
      picked.day,
      _reminderAt?.hour ?? 9,
      _reminderAt?.minute ?? 0,
    ));
  }

  Future<void> _chooseReminderTime(BuildContext context) async {
    final initial = _reminderAt == null
        ? TimeOfDay.now()
        : TimeOfDay.fromDateTime(_reminderAt!);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final date = _reminderAt ?? DateTime.now();
    setState(() => _reminderAt = DateTime(date.year, date.month, date.day, picked.hour, picked.minute));
  }
}

