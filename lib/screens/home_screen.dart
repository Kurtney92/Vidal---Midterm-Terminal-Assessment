import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

import '../database/db_helper.dart';
import '../models/task.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'api_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DBHelper.instance;
  final _firestore = FirestoreService();
  final _auth = AuthService();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isLoadingTasks = true;
  bool _isSyncing = false;
  bool _hasInternet = true;
  List<Task> _tasks = const [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _checkInternet();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _checkInternet() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (!mounted) return;
      
      bool hasConnection = connectivityResult.contains(ConnectivityResult.none) == false;
      
      // Additional check to verify actual internet access
      if (hasConnection) {
        try {
          final res = await http.get(
            Uri.parse('https://jsonplaceholder.typicode.com/posts?_limit=1'),
          ).timeout(const Duration(seconds: 5));
          hasConnection = res.statusCode >= 200 && res.statusCode < 300;
        } catch (_) {
          // If HTTP check fails but connectivity says we have connection, still allow
          // This prevents false negatives when the specific endpoint is down
        }
      }
      
      setState(() => _hasInternet = hasConnection);
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasInternet = false);
    }
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoadingTasks = true);

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        throw Exception('Not authenticated');
      }

      final tasks = await _db.getAllTasks(userId: uid);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load tasks')),
      );
    } finally {
      if (mounted) setState(() => _isLoadingTasks = false);
    }
  }

  Future<void> _addTask() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title is required')),
      );
      return;
    }

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        throw Exception('Not authenticated');
      }

      await _db.insertTask(
        Task(userId: uid, title: title, description: description, isSynced: 0),
      );
      _titleController.clear();
      _descriptionController.clear();
      await _loadTasks();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add task')),
      );
    }
  }

  Future<void> _sync() async {
    if (_isSyncing) return;

    setState(() => _isSyncing = true);

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        throw Exception('Not authenticated');
      }

      final unsynced = await _db.getUnsyncedTasks(userId: uid);
      if (unsynced.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No unsynced tasks')),
        );
        return;
      }

      for (final task in unsynced) {
        await _firestore.uploadTask(task.copyWith(userId: uid));
        if (task.id != null) {
          await _db.markTaskSynced(task.id!);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sync completed')),
      );
      await _loadTasks();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No Internet Connection')),
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logout failed')),
      );
    }
  }

  Future<void> _showAddTaskDialog() async {
    _titleController.clear();
    _descriptionController.clear();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _addTask();
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('STRM Home'),
        actions: [
          IconButton(
            onPressed: (_isSyncing || !_hasInternet) ? null : _sync,
            icon: const Icon(Icons.sync),
            tooltip: 'Sync to Firestore',
          ),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ApiScreen()),
              );
            },
            icon: const Icon(Icons.public),
            tooltip: 'API Data',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTaskDialog,
        child: const Icon(Icons.add),
      ),
      body: _isLoadingTasks
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                final messenger = ScaffoldMessenger.of(context);
                await _checkInternet();
                if (!mounted) return;
                await _loadTasks();
                if (!_hasInternet) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('No Internet')),
                  );
                }
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _tasks.length,
                separatorBuilder: (context, index) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final task = _tasks[index];
                  final synced = task.isSynced == 1;

                  return ListTile(
                    title: Text(task.title),
                    subtitle: Text(task.description),
                    trailing: Icon(
                      synced ? Icons.cloud_done : Icons.cloud_off,
                      color: synced ? Colors.green : Colors.orange,
                    ),
                  );
                },
              ),
            ),
    );
  }
}
