
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/assignment.dart';
import '../services/storage_service.dart';
import '../widgets/assignment_card.dart';
import 'add_edit_assignment_screen.dart';
import '../widgets/study_timer_card.dart';




import '../theme/theme_notifier.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final StorageService _storageService = StorageService();
  List<Assignment> _assignments = [];
  bool _isLoading = true;
  String _filter = 'All'; // All, Pending, Completed
  DateTime? _studyTargetTime;




  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    final assignments = await _storageService.getAssignments();
    final targetTime = await _storageService.getStudyTargetTime();
    setState(() {
      _assignments = assignments;
      _studyTargetTime = targetTime;
      _isLoading = false;
    });
  }




  Future<void> _saveAssignments() async {
    await _storageService.saveAssignments(_assignments);
  }

  void _addAssignment(Assignment assignment) {
    setState(() {
      _assignments.add(assignment);
      _assignments.sort((a, b) => a.dueDate.compareTo(b.dueDate)); // Sort by due date
    });
    _saveAssignments();
  }

  void _updateAssignment(Assignment updatedAssignment) {
    setState(() {
      final index = _assignments.indexWhere((a) => a.id == updatedAssignment.id);
      if (index != -1) {
        _assignments[index] = updatedAssignment;
        _assignments.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      }
    });
    _saveAssignments();
  }

  void _deleteAssignment(String id) {
    setState(() {
      _assignments.removeWhere((a) => a.id == id);
    });
    _saveAssignments();
  }

  void _toggleCompletion(Assignment assignment) {
    setState(() {
      assignment.isCompleted = !assignment.isCompleted;
    });
    _saveAssignments();
  }

  List<Assignment> get _filteredAssignments {
    if (_filter == 'Pending') {
      return _assignments.where((a) => !a.isCompleted).toList();
    } else if (_filter == 'Completed') {
      return _assignments.where((a) => a.isCompleted).toList();
    }
    return _assignments;
  }

  Future<void> _startTimer(Duration duration) async {
    final target = DateTime.now().add(duration);
    await _storageService.saveStudyTargetTime(target);
    setState(() {
      _studyTargetTime = target;
    });
  }

  Future<void> _stopTimer() async {
    await _storageService.saveStudyTargetTime(null);
    setState(() {
      _studyTargetTime = null;
    });
  }

  void _showTimerDialog() {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Set Study Timer'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              _startTimer(const Duration(minutes: 25));
              Navigator.pop(context);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text('25 Minutes'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () {
              _startTimer(const Duration(hours: 1));
              Navigator.pop(context);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text('1 Hour'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () {
              _startTimer(const Duration(hours: 2));
              Navigator.pop(context);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text('2 Hours'),
            ),
          ),
        ],
      ),
    );
  }





  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredAssignments;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Assignments', style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeNotifier,
                  builder: (context, mode, child) {
                    return Icon(
                      mode == ThemeMode.light
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                    );
                  },
                ),
                onPressed: () async {
                  final isDark = themeNotifier.value == ThemeMode.dark;
                  themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
                  await StorageService().saveIsDarkMode(!isDark);
                },
              ),
              IconButton(
                icon: const Icon(Icons.timer_outlined),
                tooltip: 'Set Study Timer',
                onPressed: _showTimerDialog,
              ),



              PopupMenuButton<String>(
                onSelected: (value) {
                  setState(() {
                    _filter = value;
                  });
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'All', child: Text('All')),
                  const PopupMenuItem(value: 'Pending', child: Text('Pending')),
                  const PopupMenuItem(value: 'Completed', child: Text('Completed')),
                ],
                icon: const Icon(Icons.filter_list),
              ),
            ],
          ),


          if (_studyTargetTime != null)
            SliverToBoxAdapter(
              child: StudyTimerCard(
                targetTime: _studyTargetTime!,
                onStop: _stopTimer,
              ),
            ),
          if (_isLoading)


            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredList.isEmpty)
             SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_turned_in_outlined, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _assignments.isEmpty
                          ? 'No assignments yet'
                          : 'No ${_filter.toLowerCase()} assignments',
                      style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                    ),
                  ],
                ).animate().fade().scale(),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final assignment = filteredList[index];
                  return AssignmentCard(
                    assignment: assignment,
                    onToggle: () => _toggleCompletion(assignment),
                    onDelete: () => _deleteAssignment(assignment.id),
                    onTap: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AddEditAssignmentScreen(assignment: assignment),
                        ),
                      );
                      if (result != null && result is Assignment) {
                        _updateAssignment(result);
                      }
                    },
                  ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1);
                },
                childCount: filteredList.length,
              ),
            ),
             const SliverPadding(padding: EdgeInsets.only(bottom: 80)) // Space for FAB
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditAssignmentScreen()),
          );
          if (result != null && result is Assignment) {
            _addAssignment(result);
          }
        },
        label: const Text('New Task'),
        icon: const Icon(Icons.add),
      ).animate().scale(delay: 500.ms),
    );
  }
}
