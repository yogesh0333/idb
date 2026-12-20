import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'design.dart';
import 'visits.dart';

class VisitForm extends StatefulWidget {
  const VisitForm({super.key, required this.store});
  final VisitStore store;

  @override
  State<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<VisitForm> {
  final shop = TextEditingController();
  final note = TextEditingController();
  Outcome? outcome;
  Uint8List? photo;
  bool saving = false;
  bool validate = false;

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> pick() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from library'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final data = await file.readAsBytes();
      if (!mounted) return;
      // Keep each row below the Android SQLite cursor window.
      if (data.length > 1500000) {
        message('Photo too large. Choose a smaller image.');
        return;
      }
      setState(() => photo = data);
    } on Exception {
      if (mounted) {
        message(
          'Couldn’t load the photo. Check permissions or try another image.',
        );
      }
    }
  }

  Future<void> save() async {
    if (saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (shop.text.trim().isEmpty || outcome == null) {
      setState(() => validate = true);
      return;
    }
    setState(() => saving = true);
    try {
      await widget.store.add(
        shop: shop.text,
        outcome: outcome!,
        note: note.text,
        time: DateTime.now(),
        photo: photo,
      );
    } on Exception {
      if (mounted) {
        setState(() => saving = false);
        message('Couldn’t save on this phone. Check storage and try again.');
      }
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  Widget label(String text, {bool optional = false}) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 7,
      children: [
        Text(text, style: type(16, weight: FontWeight.bold)),
        if (optional) Text('Optional', style: type(13, color: muted)),
      ],
    ),
  );

  InputDecoration field(String hint, {String? error}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: type(
        15,
        color: const Color(0xff74837c),
        weight: FontWeight.w400,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(16),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(forest),
      errorText: error,
      counterText: '',
    );
  }

  Widget choice(Outcome value) {
    final selected = outcome == value;
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => outcome = value);
        },
        icon: Icon(
          selected ? Icons.check_circle : value.icon,
          size: 21,
          color: selected ? forest : value.color,
        ),
        label: Text(value.label, style: type(14, weight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? mint : Colors.white,
          side: BorderSide(
            color: selected ? forest : line,
            width: selected ? 1.6 : 1,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: saving ? () {} : () => Navigator.maybePop(context),
        ),
        centerTitle: true,
        title: Text('Log visit', style: type(21, weight: FontWeight.bold)),
      ),
      bottomNavigationBar: ActionBar(
        saving ? 'Saving…' : 'Save visit',
        Icons.check_rounded,
        saving ? null : save,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            label('Shop name'),
            TextField(
              controller: shop,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (validate) setState(() {});
              },
              decoration: field(
                'Enter shop name',
                error: validate && shop.text.trim().isEmpty
                    ? 'Enter a shop name'
                    : null,
              ),
            ),
            label('Outcome'),
            Row(
              children: [
                choice(Outcome.order),
                const SizedBox(width: 10),
                choice(Outcome.followUp),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                choice(Outcome.noOrder),
                const SizedBox(width: 10),
                choice(Outcome.closed),
              ],
            ),
            if (validate && outcome == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Choose an outcome',
                  style: type(13, color: Theme.of(context).colorScheme.error),
                ),
              ),
            label('Note', optional: true),
            TextField(
              controller: note,
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: field('Anything to remember?'),
            ),
            label('Shop front', optional: true),
            if (photo == null)
              OutlinedButton.icon(
                onPressed: pick,
                icon: const Icon(Icons.add_a_photo_outlined, size: 22),
                label: Text(
                  'Add photo',
                  style: type(15, color: forest, weight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(62),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: const BorderSide(color: line),
                ),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  children: [
                    Image.memory(
                      photo!,
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: IconButton.filled(
                        tooltip: 'Remove photo',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => photo = null),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: muted,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Saves on this phone, even offline',
                    style: type(13, color: muted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
