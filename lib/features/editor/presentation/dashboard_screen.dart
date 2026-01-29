import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_guard_editor/features/editor/presentation/editor_screen.dart';
import 'package:pixel_guard_editor/features/editor/application/editor_controller.dart';
import 'package:pixel_guard_editor/features/editor/application/project_list_controller.dart';
import 'package:pixel_guard_editor/features/editor/domain/project.dart';
import 'package:pixel_guard_editor/core/theme/tokens.dart';
import 'package:pixel_guard_editor/core/widgets/capcut_components.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:io';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      appBar: AppBar(
        title: Text('Edit', style: AppText.h1),
        backgroundColor: AppColors.bg0,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: AppColors.textPrimary),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Section: New Project
            GestureDetector(
              onTap: () async {
                await ref.read(editorControllerProvider.notifier).pickImage();
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const EditorScreen()),
                  );
                }
              },
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(AppRadius.r20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 32,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'New project',
                      style: AppText.h2.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), curve: Curves.easeOut),
            
            const SizedBox(height: AppSpacing.s24),

            // Tool Grid
            Text('Quick Tools', style: AppText.h2),
            const SizedBox(height: AppSpacing.s16),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildQuickTool(Icons.auto_awesome, "AutoCut"),
                _buildQuickTool(Icons.person_outline, "Retouch"),
                _buildQuickTool(Icons.closed_caption_off, "Captions"),
                _buildQuickTool(Icons.remove_red_eye_outlined, "Enhance"),
              ],
            ),
            
            const SizedBox(height: AppSpacing.s24),

            // Project List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Projects', style: AppText.h2),
                TextButton(
                  onPressed: () {},
                  child: Text('View all', style: TextStyle(color: AppColors.accent)),
                ),
              ],
            ),
            
            // Project List Data
            Consumer(
              builder: (context, ref, child) {
                final projects = ref.watch(projectListControllerProvider);
                
                if (projects.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.folder_open, size: 48, color: AppColors.bg2),
                          const SizedBox(height: 12),
                          Text(
                            'No projects yet',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: projects.length,
                  itemBuilder: (context, index) {
                    final projectMap = projects[index];
                    final project = Project.fromMap(projectMap);
                    final thumbnail = project.thumbnailPath;
                    
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                      child: AppCard(
                        onTap: () async {
                          await ref.read(editorControllerProvider.notifier).loadProject(projectMap);
                          if (context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const EditorScreen()),
                            );
                          }
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 80,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(AppRadius.r8),
                                color: AppColors.bg2,
                                image: thumbnail != null 
                                  ? DecorationImage(
                                      image: FileImage(File(thumbnail)),
                                      fit: BoxFit.cover,
                                    ) 
                                  : null,
                              ),
                              child: thumbnail == null 
                                ? const Icon(Icons.image, color: AppColors.textTertiary) 
                                : null,
                            ),
                            const SizedBox(width: AppSpacing.s16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.name,
                                    style: AppText.body.copyWith(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "${project.lastModified.day}/${project.lastModified.month} • ${project.lastModified.hour}:${project.lastModified.minute.toString().padLeft(2, '0')}",
                                    style: AppText.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.more_vert, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: (index * 50).ms, duration: 300.ms).slideX(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickTool(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bg1,
            borderRadius: BorderRadius.circular(AppRadius.r16),
            border: Border.all(color: AppColors.stroke),
          ),
          child: Icon(icon, color: AppColors.textPrimary, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
