part of 'online_hub.dart';

class _QuestionDraft {
  String text = '';
  bool written;
  String choices = '';
  int correct = 1;
  _QuestionDraft(this.written);
  List<String> get options => written
      ? []
      : choices
            .split('\n')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
  RecordData get data => {
    'text': text.trim(),
    'choices': options,
    if (!written) 'correct': correct - 1,
  };
}

class _Editor extends StatefulWidget {
  final AssessmentRepository repo;
  final List<ContentRow> courses;
  const _Editor(this.repo, this.courses);
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final form = GlobalKey<FormState>();
  late ContentRow course = widget.courses.first;
  String? lesson;
  String kind = 'exam', title = '';
  int minutes = 30, pass = 60, limit = 1;
  DateTime? due;
  final questions = [_QuestionDraft(false)];
  String? error;
  bool busy = false;

  Future<void> pickDue() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      initialDate: due ?? now.add(const Duration(days: 7)),
    );
    if (!mounted || day == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
    );
    if (mounted && time != null) {
      setState(
        () => due = DateTime(
          day.year,
          day.month,
          day.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (due?.isAfter(DateTime.now()) == false ||
        kind == 'assignment' && due == null) {
      setState(
        () => error = context.tr(
          'اختر موعدًا قادمًا للتسليم',
          'Choose a future deadline',
        ),
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repo.create({
        'courseId': course['id'],
        'lessonId': lesson,
        'title': title.trim(),
        'kind': kind,
        'minutes': kind == 'assignment' ? 0 : minutes,
        'pass': pass,
        'maxAttempts': limit,
        'dueAt': due?.toUtc().toIso8601String(),
        'questions': questions.map((q) => q.data).toList(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = context.problem(e);
          busy = false;
        });
      }
    }
  }

  Widget number(String label, int initial, int max, ValueChanged<int> change) =>
      TextFormField(
        key: ValueKey(label),
        initialValue: '$initial',
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
        onChanged: (v) => change(int.tryParse(v) ?? 0),
        validator: (v) {
          final n = int.tryParse(v ?? '') ?? 0;
          return n < 1 || n > max ? '1 – $max' : null;
        },
      );

  Widget question(_QuestionDraft q, int index) => Card(
    key: ObjectKey(q),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${index + 1} • ${q.written ? context.tr('إجابة مكتوبة', 'Written response') : context.tr('اختيار من متعدد', 'Multiple choice')}',
                ),
              ),
              if (questions.length > 1)
                IconButton(
                  onPressed: () => setState(() => questions.remove(q)),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          TextFormField(
            maxLength: 2000,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr(
                'السؤال أو المطلوب',
                'Question or instructions',
              ),
            ),
            onChanged: (v) => q.text = v,
            validator: (v) => v!.trim().isEmpty ? context.t.invalidInput : null,
          ),
          if (!q.written) ...[
            TextFormField(
              minLines: 3,
              maxLines: 8,
              decoration: InputDecoration(
                labelText: context.tr(
                  'كل اختيار في سطر مستقل',
                  'One choice per line',
                ),
              ),
              onChanged: (v) => q.choices = v,
              validator: (_) =>
                  q.options.length < 2 ||
                      q.options.length > 8 ||
                      q.options.toSet().length != q.options.length ||
                      q.options.any((s) => s.length > 500)
                  ? context.tr(
                      'أدخل من ٢ إلى ٨ اختيارات مختلفة',
                      'Enter 2–8 distinct choices',
                    )
                  : null,
            ),
            number(
              context.tr('رقم الإجابة الصحيحة', 'Correct choice number'),
              q.correct,
              8,
              (n) => q.correct = n,
            ),
          ],
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('تقييم جديد', 'New assessment'))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              DropdownButtonFormField<String>(
                initialValue: course['id'],
                isExpanded: true,
                decoration: InputDecoration(labelText: context.t.courseLabel),
                items: [
                  for (final c in widget.courses)
                    DropdownMenuItem<String>(
                      value: c['id'],
                      child: Text(c['title']),
                    ),
                ],
                onChanged: (id) => setState(() {
                  course = widget.courses.firstWhere((c) => c['id'] == id);
                  lesson = null;
                }),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey(course['id']),
                initialValue: lesson ?? '',
                isExpanded: true,
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(context.tr('الكورس بالكامل', 'Whole course')),
                  ),
                  for (final l in course['lessons'])
                    DropdownMenuItem<String>(
                      value: l['id'],
                      child: Text(l['title']),
                    ),
                ],
                onChanged: (id) => lesson = id == '' ? null : id,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final k in ['exam', 'quiz', 'assignment'])
                    ChoiceChip(
                      label: Text(context.kind(k)),
                      selected: kind == k,
                      onSelected: (_) => setState(() {
                        kind = k;
                        if (questions.length == 1 &&
                            questions.first.text.isEmpty &&
                            questions.first.choices.isEmpty) {
                          questions[0] = _QuestionDraft(k == 'assignment');
                        }
                      }),
                    ),
                ],
              ),
              TextFormField(
                decoration: InputDecoration(
                  labelText: context.tr('العنوان', 'Title'),
                ),
                maxLength: 180,
                onChanged: (v) => title = v,
                validator: (v) =>
                    v!.trim().isEmpty ? context.t.invalidInput : null,
              ),
              if (kind != 'assignment')
                number(
                  context.tr('المدة بالدقائق', 'Minutes'),
                  minutes,
                  360,
                  (v) => minutes = v,
                ),
              number(
                context.tr('درجة النجاح من ١٠٠', 'Pass mark out of 100'),
                pass,
                100,
                (v) => pass = v,
              ),
              number(
                context.tr('عدد المحاولات', 'Attempt limit'),
                limit,
                20,
                (v) => limit = v,
              ),
              OutlinedButton.icon(
                onPressed: pickDue,
                icon: const Icon(Icons.event),
                label: Text(
                  due == null
                      ? context.tr('موعد التسليم', 'Deadline')
                      : context.date(due!),
                ),
              ),
              if (due != null)
                TextButton(
                  onPressed: () => setState(() => due = null),
                  child: Text(context.tr('مسح الموعد', 'Clear deadline')),
                ),
              for (final (i, q) in questions.indexed) question(q, i),
              if (questions.length < 50)
                Wrap(
                  spacing: 10,
                  children: [
                    for (final written in [false, true])
                      OutlinedButton(
                        onPressed: () => setState(
                          () => questions.add(_QuestionDraft(written)),
                        ),
                        child: Text(
                          written
                              ? context.tr('+ سؤال مقالي', '+ Written')
                              : context.tr('+ اختيار متعدد', '+ Choice'),
                        ),
                      ),
                  ],
                ),
              if (error != null) Text(error!),
              FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        if (questions.any(
                          (q) => !q.written && q.correct > q.options.length,
                        )) {
                          setState(
                            () => error = context.tr(
                              'راجع رقم الإجابة الصحيحة والاختيارات',
                              'Check the correct choice number',
                            ),
                          );
                          form.currentState!.validate();
                          return;
                        }
                        save();
                      },
                child: Text(context.tr('حفظ كمسودة', 'Save draft')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
