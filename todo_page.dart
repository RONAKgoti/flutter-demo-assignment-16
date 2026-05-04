import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_task_page.dart';
import 'task_model.dart';
import 'login_page.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final user = FirebaseAuth.instance.currentUser;
  String query = "";

  CollectionReference get db => FirebaseFirestore.instance
      .collection('users').doc(user!.uid).collection('tasks');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: _buildAppBar(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.deepPurple,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTaskPage())),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Task", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          _buildHeaderStats(),
          _buildSearchBox(),
          Expanded(child: _buildTaskList()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.white,
      title: const Text("My Workspace", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      actions: [
        IconButton(
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
          },
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildHeaderStats() {
    return StreamBuilder<QuerySnapshot>(
      stream: db.snapshots(),
      builder: (context, snapshot) {
        int total = snapshot.hasData ? snapshot.data!.docs.length : 0;
        int done = snapshot.hasData ? snapshot.data!.docs.where((d) => d['isDone'] == true).length : 0;
        double progress = total == 0 ? 0 : done / total;

        return Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)]),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Today's Progress", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: progress, backgroundColor: Colors.white24, color: Colors.white, minHeight: 8),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _statItem(total.toString(), "Tasks"),
                  _statItem(done.toString(), "Completed"),
                  _statItem("${(progress * 100).toInt()}%", "Score"),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statItem(String val, String label) {
    return Column(children: [
      Text(val, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ]);
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: TextField(
        onChanged: (v) => setState(() => query = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: "Search your tasks...",
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildTaskList() {
    return StreamBuilder<QuerySnapshot>(
      stream: db.orderBy('time', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final docs = snapshot.data?.docs ?? [];
        final tasks = docs.map((d) => Task.fromFirestore(d)).where((t) => t.title.toLowerCase().contains(query)).toList();

        if (tasks.isEmpty) {
          return Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.task_alt, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 10),
              Text("No tasks found", style: TextStyle(color: Colors.grey[400], fontSize: 16)),
            ],
          ));
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: tasks.length,
          itemBuilder: (context, i) {
            final task = tasks[i];
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
              ),
              child: ListTile(
                leading: Checkbox(
                  value: task.isDone,
                  shape: const CircleBorder(),
                  activeColor: Colors.green,
                  onChanged: (v) => db.doc(task.id).update({'isDone': v}),
                ),
                title: Text(task.title, style: TextStyle(fontWeight: FontWeight.bold, decoration: task.isDone ? TextDecoration.lineThrough : null, color: task.isDone ? Colors.grey : Colors.black)),
                subtitle: Text(task.category, style: TextStyle(color: task.category == 'Work' ? Colors.blue : Colors.orange, fontSize: 12)),
                trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => db.doc(task.id).delete()),
              ),
            );
          },
        );
      },
    );
  }
}
