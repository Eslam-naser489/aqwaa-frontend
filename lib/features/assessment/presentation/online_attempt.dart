part of 'online_hub.dart';

class _AttemptPage extends StatefulWidget {
  final AssessmentRepository repo;
  final Attempt attempt;
  final bool review;
  const _AttemptPage(this.repo, this.attempt, this.review);
  @override
  State<_AttemptPage> createState() => _AttemptState();
}

class _AttemptState extends State<_AttemptPage> {
  late Attempt current = widget.attempt;
  late final answers = [...current.answers];
  bool busy = false, dirty = false;
  String? error;
  Timer? timer, debounce;
  late String grade = current.grade?.toString() ?? '',
      feedback = current.feedback;
  Duration get left => current.deadline.difference(DateTime.now());
  @override
  void initState() {
    super.initState();
    if (!widget.review) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (left.isNegative && ModalRoute.of(context)?.isCurrent == true) {
          timer?.cancel();
          Navigator.pop(context);
        } else {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    debounce?.cancel();
    super.dispose();
  }

  void change(int i, String value) {
    setState(() {
      answers[i] = value;
      dirty = true;
    });
    schedule();
  }

  void schedule() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 700), () => save(false));
  }

  Future<void> save(bool submit) async {
    if (busy) return;
    debounce?.cancel();
    if (widget.review) {
      final value = int.tryParse(grade);
      if (value == null || value < 0 || value > 100) {
        setState(() => error = context.t.invalidInput);
        return;
      }
    }
    setState(() {
      busy = true;
      dirty = false;
      error = null;
    });
    try {
      if (widget.review) {
        await widget.repo.grade(current, int.parse(grade), feedback);
      } else {
        current = await widget.repo.answer(current, [...answers], submit);
      }
      if (!mounted) return;
      if (submit && ModalRoute.of(context)?.isCurrent == true) {
        timer?.cancel();
        Navigator.pop(context);
        return;
      }
      setState(() => busy = false);
      if (dirty) schedule();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = context.problem(e);
          busy = false;
          dirty = true;
        });
      }
    }
  }

  Widget question(int i, RecordData q) {
    final choices = q['choices'] as List;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              '${i + 1}. ${q['text']}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (choices.isEmpty)
              TextFormField(
                initialValue: answers[i],
                readOnly: widget.review,
                minLines: 3,
                maxLines: 10,
                maxLength: 8000,
                decoration: InputDecoration(
                  labelText: context.tr('الإجابة', 'Answer'),
                ),
                onChanged: (v) => change(i, v),
              )
            else
              for (final (j, choice) in choices.indexed)
                ListTile(
                  selected: answers[i] == '$j',
                  leading: Icon(
                    answers[i] == '$j'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(choice),
                  trailing: q['correct'] == j
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: widget.review ? null : () => change(i, '$j'),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final manual =
        widget.review && current.questions.any((q) => q['correct'] == null);
    return Scaffold(
      appBar: AppBar(
        title: Text(current.title),
        actions: [
          if (!widget.review)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(left.toString().split('.').first),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text('${current.student} • ${current.course}'),
              for (final (i, q) in current.questions.indexed) question(i, q),
              if (manual) ...[
                TextFormField(
                  initialValue: grade,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr(
                      'الدرجة الكلية من ١٠٠',
                      'Overall score out of 100',
                    ),
                  ),
                  onChanged: (v) => grade = v,
                ),
                TextFormField(
                  initialValue: feedback,
                  maxLength: 2000,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: context.tr('ملاحظات التصحيح', 'Feedback'),
                  ),
                  onChanged: (v) => feedback = v,
                ),
              ] else if (widget.review)
                Text('${current.grade}/100'),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (busy) const LinearProgressIndicator(color: gold),
              if (!widget.review)
                OutlinedButton(
                  onPressed: busy ? null : () => save(false),
                  child: Text(
                    dirty
                        ? context.tr('حفظ الإجابات', 'Save answers')
                        : context.tr('الإجابات محفوظة', 'Answers saved'),
                  ),
                ),
              if (!widget.review || manual)
                FilledButton(
                  onPressed: busy ? null : () => save(true),
                  child: Text(
                    manual
                        ? context.tr('اعتماد الدرجة', 'Save grade')
                        : context.tr('تسليم نهائي', 'Submit final answers'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
