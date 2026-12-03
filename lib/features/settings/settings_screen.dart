import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/providers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('settings ⚙️')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
        children: [
          // Profile card
          DaeriCard(
            color: AppColors.dustyRose.withAlpha(50),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.push('/profile/edit'),
                  child: Container(
                    width: 60, height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.dustyRose,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (settings.displayName.isEmpty
                                ? 'D'
                                : settings.displayName[0])
                            .toUpperCase(),
                        style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(settings.displayName,
                          style: AppTextStyles.titleLarge),
                      const SizedBox(height: 2),
                      Text('your personal space 🌸',
                          style: AppTextStyles.bodyMedium),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => _editName(context, settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // About
          const Text('about', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            child: Column(
              children: const [
                _AboutTile(icon: '🌸', label: 'daeri v1.0.0'),
                Divider(height: 1),
                _AboutTile(icon: '💜', label: 'made with love, just for you'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editName(BuildContext context, SettingsProvider settings) {
    final ctrl = TextEditingController(text: settings.displayName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('your name'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'enter name…'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('cancel')),
          ElevatedButton(
            onPressed: () {
              settings.updateDisplayName(ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text('save'),
          ),
        ],
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile({required this.icon, required this.label});
  final String icon, label;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Text(icon, style: const TextStyle(fontSize: 20)),
    title: Text(label, style: AppTextStyles.bodyLarge),
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    dense: true,
  );
}
