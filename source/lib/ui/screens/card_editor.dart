import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';

/// Add or edit one card. Returns true when something was saved.
class CardEditorScreen extends StatefulWidget {
  const CardEditorScreen({super.key, required this.store, required this.deckId, this.card});

  final StudyStore store;
  final String deckId;
  final Flashcard? card;

  @override
  State<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends State<CardEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _front;
  late final TextEditingController _back;

  @override
  void initState() {
    super.initState();
    _front = TextEditingController(text: widget.card?.front ?? '');
    _back = TextEditingController(text: widget.card?.back ?? '');
  }

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.card;
    if (existing == null) {
      await widget.store.addCard(
        deckId: widget.deckId,
        front: _front.text,
        back: _back.text,
      );
    } else {
      await widget.store.updateCard(existing.copyWith(
        front: _front.text.trim(),
        back: _back.text.trim(),
      ));
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.card == null ? 'كارت جديد' : 'تعديل الكارت',
            style: Theme.of(context).textTheme.titleLarge),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text('السؤال', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 7),
            TextFormField(
              controller: _front,
              maxLines: 4,
              minLines: 2,
              decoration: const InputDecoration(hintText: 'مثال: إيه الفرق بين Future و Stream؟'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'اكتب السؤال' : null,
            ),
            const SizedBox(height: 16),
            Text('الإجابة', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 7),
            TextFormField(
              controller: _back,
              maxLines: 8,
              minLines: 4,
              decoration: const InputDecoration(hintText: 'إجابة قصيرة وواضحة'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'اكتب الإجابة' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Text(widget.card == null ? 'ضيف الكارت' : 'احفظ التعديل'),
            ),
          ],
        ),
      ),
    );
  }
}
