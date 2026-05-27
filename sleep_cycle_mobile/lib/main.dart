import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SleepCycleApp());
}

class SleepCycleApp extends StatelessWidget {
  const SleepCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SleepCycle AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF7C3AED),
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF3B82F6),
        ),
        fontFamily: 'Outfit', // Assuming you'll add the font, using default for now
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 1; // Default to schedule
  
  List<Map<String, String>> classes = [];
  TimeOfDay? customWakeTime;
  final int prepTimeMinutes = 90;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  // Mini Database: Load from SharedPreferences
  Future<void> _loadClasses() async {
    final prefs = await SharedPreferences.getInstance();
    final String? classesJson = prefs.getString('saved_classes');
    if (classesJson != null) {
      final List<dynamic> decoded = jsonDecode(classesJson);
      setState(() {
        classes = decoded.map((e) => Map<String, String>.from(e)).toList();
      });
    } else {
      // Default classes
      setState(() {
        classes = [
          {'id': '1', 'time': '09:00', 'title': 'Advanced Calculus', 'desc': 'Room 302'},
          {'id': '2', 'time': '11:30', 'title': 'Computer Science', 'desc': 'Lab 4'},
        ];
      });
      _saveClasses();
    }
  }

  // Mini Database: Save to SharedPreferences
  Future<void> _saveClasses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_classes', jsonEncode(classes));
  }

  void _addClass(String time, String title, String desc) {
    setState(() {
      classes.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'time': time,
        'title': title,
        'desc': desc,
      });
      // Sort classes
      classes.sort((a, b) => a['time']!.compareTo(b['time']!));
    });
    _saveClasses();
  }

  void _removeClass(String id) {
    setState(() {
      classes.removeWhere((c) => c['id'] == id);
    });
    _saveClasses();
  }

  TimeOfDay _calculateSmartWakeTime() {
    if (classes.isEmpty) return const TimeOfDay(hour: 8, minute: 0);
    
    final earliestClass = classes.first;
    final parts = earliestClass['time']!.split(':');
    final classTime = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
    
    final wakeTime = classTime.subtract(Duration(minutes: prepTimeMinutes));
    return TimeOfDay(hour: wakeTime.hour, minute: wakeTime.minute);
  }

  List<Map<String, dynamic>> _calculateBedtimes(TimeOfDay wakeTime) {
    final now = DateTime.now();
    DateTime wakeDate = DateTime(now.year, now.month, now.day, wakeTime.hour, wakeTime.minute);
    
    if (wakeDate.isBefore(now)) {
      wakeDate = wakeDate.add(const Duration(days: 1));
    }

    List<Map<String, dynamic>> bedtimes = [];
    for (int cycles = 6; cycles >= 3; cycles--) {
      // 90 mins * cycles + 15 mins to fall asleep
      final bedTimeDate = wakeDate.subtract(Duration(minutes: cycles * 90 + 15));
      bedtimes.add({
        'time': DateFormat('HH:mm').format(bedTimeDate),
        'cycles': cycles,
        'duration': '${(cycles * 90) / 60}h',
      });
    }
    return bedtimes;
  }

  void _showAddClassModal() {
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF12121A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24, right: 24, top: 24,
          ),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Add New Class', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  ListTile(
                    title: const Text('Time'),
                    trailing: Text(selectedTime.format(context), style: const TextStyle(fontSize: 18, color: Color(0xFF7C3AED))),
                    onTap: () async {
                      final time = await showTimePicker(context: context, initialTime: selectedTime);
                      if (time != null) {
                        setModalState(() => selectedTime = time);
                      }
                    },
                  ),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Subject (e.g. History)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Location / Details'),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (titleController.text.isNotEmpty) {
                        final timeStr = '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';
                        _addClass(timeStr, titleController.text, descController.text);
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Save Class'),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            }
          ),
        );
      }
    );
  }

  Widget _buildAlarmTab() {
    final wakeTime = customWakeTime ?? _calculateSmartWakeTime();
    final bedtimes = _calculateBedtimes(wakeTime);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFF12121A).withOpacity(0.7),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              children: [
                const Icon(Icons.nights_stay, size: 48, color: Color(0xFF7C3AED)),
                const SizedBox(height: 16),
                Text(
                  DateFormat('HH:mm').format(DateTime.now()),
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wb_sunny, size: 16, color: Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      Text(
                        'Wake up at ${wakeTime.format(context)}',
                        style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                if (customWakeTime == null && classes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'AI Calculated from first class',
                      style: TextStyle(color: const Color(0xFF7C3AED).withOpacity(0.8), fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('Manual Override'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white10),
                  onPressed: () async {
                    final time = await showTimePicker(context: context, initialTime: wakeTime);
                    if (time != null) setState(() => customWakeTime = time);
                  },
                ),
                if (customWakeTime != null)
                  TextButton(
                    onPressed: () => setState(() => customWakeTime = null),
                    child: const Text('Reset to Smart Time', style: TextStyle(color: Color(0xFF3B82F6))),
                  )
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Optimal Bedtimes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: bedtimes.map((bt) {
              final isFirst = bedtimes.indexOf(bt) == 0;
              return Container(
                decoration: BoxDecoration(
                  color: isFirst ? const Color(0xFF7C3AED).withOpacity(0.15) : Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isFirst ? const Color(0xFF7C3AED).withOpacity(0.5) : Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(bt['time'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    Text('Fall asleep', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5))),
                    const SizedBox(height: 4),
                    Text('${bt['cycles']} Cycles', style: const TextStyle(fontSize: 12, color: Color(0xFF3B82F6))),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF12121A).withOpacity(0.7),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.calendar_today, size: 20),
                  SizedBox(width: 8),
                  Text("Tomorrow's Classes", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              if (classes.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: Text("No classes scheduled yet", style: TextStyle(color: Colors.grey))),
                ),
              ...classes.map((cls) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0A0F),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(cls['time']!, style: const TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cls['title']!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(cls['desc']!, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.grey),
                      onPressed: () => _removeClass(cls['id']!),
                    )
                  ],
                ),
              )),
              ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Class'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _showAddClassModal,
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _buildStatsTab() {
    final wakeTime = customWakeTime ?? _calculateSmartWakeTime();
    final bedtimes = _calculateBedtimes(wakeTime);
    
    String aiMessage = 'У вас пока нет расписания. Добавьте пары, чтобы ИИ смог анализировать ваш режим сна.';
    String titleText = 'AI Sleep Analysis';
    
    if (classes.isNotEmpty && bedtimes.length > 1) {
      final firstClass = classes.first;
      final recommendedBedtime = bedtimes[1]; // 5 cycles (7.5 hours) is optimal
      
      aiMessage = 'Ваша самая ранняя пара ("${firstClass['title']}") начинается в ${firstClass['time']}. '
          'Учитывая время на сборы ($prepTimeMinutes мин), вам нужно проснуться в ${wakeTime.format(context)}.\n\n'
          '🧠 Анализ ИИ:\n'
          'Чтобы пройти 5 полных циклов сна (глубокий + быстрый) и чувствовать себя на 100% бодрым, '
          'ИИ настоятельно рекомендует лечь спать ровно в ${recommendedBedtime['time']}.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF12121A).withOpacity(0.7),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.psychology, size: 64, color: Color(0xFF7C3AED)),
              const SizedBox(height: 16),
              Text(titleText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.3)),
                ),
                child: Text(
                  aiMessage,
                  textAlign: TextAlign.left,
                  style: const TextStyle(color: Colors.white, height: 1.5, fontSize: 15),
                ),
              ),
              const SizedBox(height: 16),
              if (classes.isNotEmpty)
                const Text(
                  '💡 Совет: Отложите телефон за 30 минут до сна.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SleepCycle AI', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: CircleAvatar(backgroundColor: Color(0xFF12121A), child: Icon(Icons.person, color: Colors.white, size: 20)))
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildAlarmTab(),
          _buildScheduleTab(),
          _buildStatsTab(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF12121A).withOpacity(0.9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BottomNavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: const Color(0xFF7C3AED),
            unselectedItemColor: Colors.grey,
            showSelectedLabels: false,
            showUnselectedLabels: false,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.access_time), label: 'Alarm'),
              BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: 'Schedule'),
              BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
            ],
          ),
        ),
      ),
    );
  }
}
