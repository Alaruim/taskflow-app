import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'models/weather.dart';
import 'models/task.dart';
import 'services/yandex_weather_service.dart';
import 'services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TaskFlow',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Task> tasks = [
  ];

  Weather? currentWeather; 
  
  @override
  void initState() {
    super.initState();
    _loadTasks();
    _loadWeather();
  }

  void _loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = prefs.getString('tasks');
      
      if (tasksJson != null) {
        final List<dynamic> tasksList = json.decode(tasksJson);
        setState(() {
          tasks = tasksList.map((item) => Task.fromJson(item)).toList();
        });
        print('Задачи загружены: ${tasks.length} задач');
      }
    } catch (e) {
      print('Ошибка загрузки задач: $e');
    }
  }

  void _saveTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = json.encode(tasks.map((task) => task.toJson()).toList());
      await prefs.setString('tasks', tasksJson);
      print('Задачи сохранены: ${tasks.length} задач');
    } catch (e) {
      print('Ошибка сохранения задач: $e');
    }
  }

  void _addTask(String title) {
  setState(() {
    tasks.add(Task(title: title, isDone: false));
  });
  _saveTasks();  
  }

  void _toggleTask(int index) {
    setState(() {
      tasks[index].isDone = !tasks[index].isDone;
    });
    _saveTasks();  
  }

  void _deleteTask(int index) {
    setState(() {
      tasks.removeAt(index);
    });
    _saveTasks(); 
  }

  void _showEditDialog(BuildContext context, int index) {
    final textController = TextEditingController(text: tasks[index].title);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Редактировать задачу'),
        content: TextField(controller: textController),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (textController.text.trim().isNotEmpty) {
                setState(() {
                  tasks[index].title = textController.text.trim();
                });
                _saveTasks();  
                Navigator.pop(context);
              }
            },
            child: Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('TaskFlow - Менеджер задач'),
        backgroundColor: Colors.blue,
      ),
      body: Container(
        color: Colors.grey[50],
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              color: Colors.blue[50],
              child: Row(
                children: [
                  Icon(Icons.cloud, color: Colors.blue),
                  SizedBox(width: 10),
                  Expanded(
                    child: currentWeather == null 
                        ? Text('Загрузка погоды...', style: TextStyle(color: Colors.red))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${currentWeather!.temperature.round()}°C, ${currentWeather!.description}',
                              ),
                            ],
                          ),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh),
                    onPressed: _loadWeather,
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.all(16),
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Мои задачи',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${tasks.where((task) => task.isDone).length} из ${tasks.length} выполнено',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  return Card(
                    margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: Checkbox(
                        value: task.isDone,
                        onChanged: (_) => _toggleTask(index),
                      ),
                      title: Text(
                        task.title,
                        style: TextStyle(
                          decoration: task.isDone ? TextDecoration.lineThrough : TextDecoration.none,
                          color: task.isDone ? Colors.grey : Colors.black,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showEditDialog(context, index),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteTask(index),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAddTaskDialog(context);
        },
        child: Icon(Icons.add),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final textController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Новая задача'),
        content: TextField(
          controller: textController,
          decoration: InputDecoration(hintText: 'Введите название задачи'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (textController.text.trim().isNotEmpty) {
                _addTask(textController.text.trim());
                Navigator.pop(context);
              }
            },
            child: Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _loadWeather() async {
    print('🔄 Получение местоположения...');
    
    try {
      final position = await LocationService.getCurrentLocation();
      print('Координаты: ${position.latitude}, ${position.longitude}');
      
      final weather = await YandexWeatherService.getWeather(
        position.latitude, 
        position.longitude
      );
      
      print('Яндекс.Погода: ${weather.temperature}°C');
      
      setState(() {
        currentWeather = weather;
      });
      
    } catch (e) {
      print('Ошибка: $e');
    }
  }
}