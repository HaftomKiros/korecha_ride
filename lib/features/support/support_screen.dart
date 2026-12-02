import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../data/ride_service.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cases = context.watch<RideService>().cases;

    return Scaffold(
      appBar: AppBar(title: Text(S.of(context, 'support.title'))),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KorechaColors.deepGreen,
        foregroundColor: KorechaColors.gold,
        onPressed: () => _openNewCase(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(S.of(context, 'support.newCase')),
      ),
      body: cases.isEmpty
          ? Center(child: Text(S.of(context, 'support.title')))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: cases.length,
              itemBuilder: (context, i) {
                final c = cases[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: c.urgent
                            ? Colors.red.withValues(alpha: 0.12)
                            : KorechaColors.gold.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        c.urgent
                            ? Icons.warning_rounded
                            : Icons.support_agent_rounded,
                        color: c.urgent ? Colors.red : KorechaColors.gold,
                      ),
                    ),
                    title: Text(
                      c.subject,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(c.message),
                    trailing: c.urgent
                        ? _tag(context, S.of(context, 'support.urgent'), Colors.red)
                        : _tag(
                            context,
                            S.of(context, 'support.open'),
                            KorechaColors.deepGreen,
                          ),
                  ),
                );
              },
            ),
    );
  }

  Widget _tag(BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _openNewCase(BuildContext context) {
    final subjectController = TextEditingController();
    final messageController = TextEditingController();
    bool urgent = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.of(sheetContext, 'support.newCase'),
                style: Theme.of(sheetContext)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: subjectController,
                decoration: InputDecoration(
                  label: Text(S.of(sheetContext, 'support.subject')),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: messageController,
                minLines: 3,
                maxLines: 5,
                decoration: InputDecoration(
                  label: Text(S.of(sheetContext, 'support.message')),
                ),
              ),
              CheckboxListTile(
                value: urgent,
                onChanged: (v) =>
                    setSheetState(() => urgent = v ?? false),
                title: Text(S.of(sheetContext, 'support.safety')),
                secondary: const Icon(
                  Icons.warning_rounded,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (subjectController.text.isEmpty) return;
                    sheetContext.read<RideService>().addSupportCase(
                          subject: subjectController.text,
                          message: messageController.text.isEmpty
                              ? '-'
                              : messageController.text,
                          urgent: urgent,
                        );
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          S.of(context, 'support.submitted'),
                        ),
                      ),
                    );
                  },
                  child: Text(S.of(sheetContext, 'support.submit')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
