import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide SelectionArea;
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF08080F),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const FarmiApp());
}

class FarmiApp extends StatelessWidget {
  const FarmiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF08080F),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF8E8CFF),
        secondary: Color(0xFF5EEAD4),
        surface: Color(0xFF12121D),
        error: Color(0xFFFF6B81),
      ),
      fontFamily: '.SF Pro Display',
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF1C1C2A),
        contentTextStyle: TextStyle(
          color: Color(0xFFF5F3FF),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    );

    return CupertinoApp(
      title: 'Farmi Focus',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF8E8CFF),
        scaffoldBackgroundColor: const Color(0xFF08080F),
        barBackgroundColor: const Color(0xFF0E0E18),
      ),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: base,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const OrganizerHomePage(),
    );
  }
}

class TaskItem {
  TaskItem({
    required this.id,
    required this.title,
    this.done = false,
    required this.createdAt,
  });

  final String id;
  String title;
  bool done;
  final DateTime createdAt;
}

class OrganizerHomePage extends StatefulWidget {
  const OrganizerHomePage({super.key});

  @override
  State<OrganizerHomePage> createState() => _OrganizerHomePageState();
}

class _OrganizerHomePageState extends State<OrganizerHomePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _taskController = TextEditingController();
  final FocusNode _taskFocus = FocusNode();
  final ScrollController _listScroll = ScrollController();

  late final AnimationController _glowController;

  final List<TaskItem> _tasks = <TaskItem>[
    TaskItem(
      id: 'welcome-1',
      title: 'Настроить фокус-сессию на 25 минут',
      createdAt: DateTime.now(),
    ),
    TaskItem(
      id: 'welcome-2',
      title: 'Выписать три главные задачи дня',
      done: true,
      createdAt: DateTime.now(),
    ),
    TaskItem(
      id: 'welcome-3',
      title: 'Сделать короткий перерыв и размяться',
      createdAt: DateTime.now(),
    ),
  ];

  int _selectedTab = 0;
  int _filterIndex = 0;
  int _timerDurationMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _isTimerRunning = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _glowController.dispose();
    _taskController.dispose();
    _taskFocus.dispose();
    _listScroll.dispose();
    super.dispose();
  }

  int get _completedCount => _tasks.where((TaskItem t) => t.done).length;

  double get _progress {
    if (_tasks.isEmpty) return 0;
    return _completedCount / _tasks.length;
  }

  List<TaskItem> get _visibleTasks {
    switch (_filterIndex) {
      case 1:
        return _tasks.where((TaskItem t) => !t.done).toList();
      case 2:
        return _tasks.where((TaskItem t) => t.done).toList();
      default:
        return _tasks;
    }
  }

  void _haptic() {
    HapticFeedback.lightImpact();
  }

  void _addTask() {
    final String raw = _taskController.text.trim();
    if (raw.isEmpty) {
      _haptic();
      _showSnack('Введите название задачи');
      return;
    }

    setState(() {
      _tasks.insert(
        0,
        TaskItem(
          id: 'task-${DateTime.now().microsecondsSinceEpoch}',
          title: raw,
          createdAt: DateTime.now(),
        ),
      );
      _filterIndex = 0;
    });
    _taskController.clear();
    _taskFocus.requestFocus();
    _haptic();
    _showSnack('Задача добавлена');
  }

  void _toggleTask(TaskItem task) {
    setState(() {
      task.done = !task.done;
    });
    _haptic();
  }

  void _removeTask(TaskItem task) {
    setState(() {
      _tasks.removeWhere((TaskItem t) => t.id == task.id);
    });
    _haptic();
    _showSnack('Задача удалена');
  }

  void _clearCompleted() {
    if (_completedCount == 0) {
      _haptic();
      _showSnack('Нет выполненных задач');
      return;
    }
    setState(() {
      _tasks.removeWhere((TaskItem t) => t.done);
    });
    _haptic();
    _showSnack('Выполненные задачи очищены');
  }

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    setState(() {
      _selectedTab = index;
    });
    _haptic();
  }

  void _selectFilter(int index) {
    if (_filterIndex == index) return;
    setState(() {
      _filterIndex = index;
    });
    _haptic();
  }

  void _applyDuration(int minutes) {
    _ticker?.cancel();
    setState(() {
      _isTimerRunning = false;
      _timerDurationMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
    _haptic();
  }

  void _toggleTimer() {
    if (_isTimerRunning) {
      _ticker?.cancel();
      setState(() {
        _isTimerRunning = false;
      });
      _haptic();
      _showSnack('Таймер на паузе');
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _timerDurationMinutes * 60;
    }

    setState(() {
      _isTimerRunning = true;
    });
    _haptic();
    _showSnack('Фокус-сессия запущена');

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTimerRunning = false;
        });
        _haptic();
        _showSnack('Сессия завершена — время отдохнуть');
      } else {
        setState(() {
          _remainingSeconds -= 1;
        });
      }
    });
  }

  void _resetTimer() {
    _ticker?.cancel();
    setState(() {
      _isTimerRunning = false;
      _remainingSeconds = _timerDurationMinutes * 60;
    });
    _haptic();
    _showSnack('Таймер сброшен');
  }

  Future<void> _copyDeveloperNickname() async {
    await Clipboard.setData(const ClipboardData(text: '@farmideveloper'));
    _haptic();
    if (!mounted) return;
    _showSnack('Ник @farmideveloper скопирован');
  }

  void _showSnack(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        content: Row(
          children: <Widget>[
            const Icon(
              CupertinoIcons.checkmark_seal_fill,
              color: Color(0xFF5EEAD4),
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  String get _formattedTime {
    final int minutes = _remainingSeconds ~/ 60;
    final int seconds = _remainingSeconds % 60;
    final String m = minutes.toString().padLeft(2, '0');
    final String s = seconds.toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08080F),
      body: Stack(
        children: <Widget>[
          const _AmbientBackground(),
          SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                _buildHeader(),
                Expanded(
                  child: IndexedStack(
                    index: _selectedTab,
                    children: <Widget>[
                      _buildTasksTab(),
                      _buildFocusTab(),
                      _buildAboutTab(),
                    ],
                  ),
                ),
                _DeveloperBanner(
                  onCopy: _copyDeveloperNickname,
                ),
                _buildBottomBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final List<String> titles = <String>['Органайзер', 'Фокус', 'О приложении'];
    final List<String> subtitles = <String>[
      'Управляйте задачами легко и спокойно',
      'Глубокая концентрация без шума',
      'Farmi Focus • iOS edition',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFF8E8CFF), Color(0xFF5EEAD4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x558E8CFF),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.sparkles,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  titles[_selectedTab],
                  style: const TextStyle(
                    color: Color(0xFFF5F3FF),
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitles[_selectedTab],
                  style: const TextStyle(
                    color: Color(0xFF8B8BA7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0x14FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x1FFFFFFF)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  CupertinoIcons.flame_fill,
                  color: Color(0xFFFFB86B),
                  size: 14,
                ),
                const SizedBox(width: 5),
                Text(
                  '$_completedCount/${_tasks.length}',
                  style: const TextStyle(
                    color: Color(0xFFE8E4FF),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksTab() {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: _GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _taskController,
                        focusNode: _taskFocus,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addTask(),
                        style: const TextStyle(
                          color: Color(0xFFF5F3FF),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Новая задача...',
                          hintStyle: TextStyle(
                            color: Color(0xFF77779A),
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _addTask,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: <Color>[
                              Color(0xFF8E8CFF),
                              Color(0xFF6C63FF),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x668E8CFF),
                              blurRadius: 18,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          CupertinoIcons.add,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ProgressBar(progress: _progress),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: <Widget>[
              _FilterChip(
                label: 'Все',
                count: _tasks.length,
                selected: _filterIndex == 0,
                onTap: () => _selectFilter(0),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Активные',
                count: _tasks.where((TaskItem t) => !t.done).length,
                selected: _filterIndex == 1,
                onTap: () => _selectFilter(1),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Готово',
                count: _completedCount,
                selected: _filterIndex == 2,
                onTap: () => _selectFilter(2),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _clearCompleted,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0x14FF6B81),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    CupertinoIcons.trash,
                    color: Color(0xFFFF8A9C),
                    size: 17,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _visibleTasks.isEmpty
              ? _EmptyState(
                  text: _filterIndex == 2
                      ? 'Пока нет выполненных задач'
                      : 'Список пуст — добавьте первую задачу',
                )
              : ListView.builder(
                  controller: _listScroll,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  itemCount: _visibleTasks.length,
                  itemBuilder: (BuildContext context, int index) {
                    final TaskItem task = _visibleTasks[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TaskTile(
                        key: ValueKey<String>(task.id),
                        task: task,
                        onToggle: () => _toggleTask(task),
                        onDelete: () => _removeTask(task),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFocusTab() {
    final double total = (_timerDurationMinutes * 60).toDouble();
    final double progress = total == 0
        ? 0
        : ((total - _remainingSeconds) / total).clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: <Widget>[
          _GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _DurationChip(
                      label: '25 мин',
                      selected: _timerDurationMinutes == 25,
                      onTap: () => _applyDuration(25),
                    ),
                    const SizedBox(width: 8),
                    _DurationChip(
                      label: '50 мин',
                      selected: _timerDurationMinutes == 50,
                      onTap: () => _applyDuration(50),
                    ),
                    const SizedBox(width: 8),
                    _DurationChip(
                      label: '5 мин',
                      selected: _timerDurationMinutes == 5,
                      onTap: () => _applyDuration(5),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: 236,
                  height: 236,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _glowController,
                        builder: (BuildContext context, Widget? child) {
                          final double pulse =
                              0.55 + 0.45 * _glowController.value;
                          final double glowSize = 220 * pulse.clamp(0.85, 1.0);
                          return Container(
                            width: glowSize,
                            height: glowSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: Color.fromRGBO(
                                    0x8E,
                                    0x8C,
                                    0xFF,
                                    0.22 + 0.12 * pulse,
                                  ),
                                  blurRadius: 60,
                                  spreadRadius: 8,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      SizedBox(
                        width: 236,
                        height: 236,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 7,
                          strokeCap: StrokeCap.round,
                          backgroundColor: const Color(0x1AFFFFFF),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF8E8CFF),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _formattedTime,
                            style: const TextStyle(
                              color: Color(0xFFF8F7FF),
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isTimerRunning ? 'ФОКУС' : 'ПАУЗА',
                            style: TextStyle(
                              color: _isTimerRunning
                                  ? const Color(0xFF5EEAD4)
                                  : const Color(0xFF8B8BA7),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    GestureDetector(
                      onTap: _resetTimer,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0x14FFFFFF),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0x1FFFFFFF),
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.arrow_counterclockwise,
                          color: Color(0xFFD4D1F5),
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: _toggleTimer,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isTimerRunning
                                ? const <Color>[
                                    Color(0xFFFF8FA3),
                                    Color(0xFFFF6B81),
                                  ]
                                : const <Color>[
                                    Color(0xFF9694FF),
                                    Color(0xFF6C63FF),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: _isTimerRunning
                                  ? const Color(0x73FF6B81)
                                  : const Color(0x738E8CFF),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isTimerRunning
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _applyDuration(_timerDurationMinutes),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0x14FFFFFF),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0x1FFFFFFF),
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.speedometer,
                          color: Color(0xFFD4D1F5),
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0x225EEAD4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    CupertinoIcons.lightbulb,
                    color: Color(0xFF5EEAD4),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Совет для фокуса',
                        style: TextStyle(
                          color: Color(0xFFF5F3FF),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Уберите телефон отвлекающие факторы и работайте '
                        'одним коротким спринтом — мозг любит ясность.',
                        style: TextStyle(
                          color: Color(0xFF8B8BA7),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: <Widget>[
          _GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFF8E8CFF), Color(0xFF5EEAD4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x668E8CFF),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Farmi Focus',
                  style: TextStyle(
                    color: Color(0xFFF8F7FF),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Умный органайзер и фокус-таймер для iOS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF8B8BA7),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x14FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Версия 1.0.0 • by @farmideveloper',
                    style: TextStyle(
                      color: Color(0xFFB8B5DD),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                _AboutRow(
                  icon: CupertinoIcons.checkmark_alt_circle,
                  title: 'Задачи',
                  subtitle: 'Добавляйте, отмечайте и удаляйте в один тап',
                ),
                const Divider(color: Color(0x1AFFFFFF), height: 24),
                _AboutRow(
                  icon: CupertinoIcons.timer,
                  title: 'Фокус-сессии',
                  subtitle: 'Таймер 25, 50 или 5 минут с живым прогрессом',
                ),
                const Divider(color: Color(0x1AFFFFFF), height: 24),
                _AboutRow(
                  icon: CupertinoIcons.heart_fill,
                  title: 'Сделано с любовью',
                  subtitle: 'Минималистичный тёмный дизайн и плавные анимации',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    const List<IconData> icons = <IconData>[
      CupertinoIcons.checkmark_alt_circle_fill,
      CupertinoIcons.timer_fill,
      CupertinoIcons.info_circle_fill,
    ];
    const List<String> labels = <String>[
      'Задачи',
      'Фокус',
      'О приложении',
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Color(0xCC0B0B15),
        border: Border(
          top: BorderSide(color: Color(0x14FFFFFF)),
        ),
      ),
      child: Row(
        children: List<Widget>.generate(3, (int index) {
          final bool selected = _selectedTab == index;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _selectTab(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0x1F8E8CFF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      icons[index],
                      color: selected
                          ? const Color(0xFFB9B7FF)
                          : const Color(0xFF77779A),
                      size: 20,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      labels[index],
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFFE9E7FF)
                            : const Color(0xFF77779A),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Color(0xFF0B0B16),
                    Color(0xFF08080F),
                    Color(0xFF0C0A16),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned(
            top: -120,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    const Color(0x478E8CFF),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 260,
            right: -130,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    const Color(0x245EEAD4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -160,
            left: 30,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    const Color(0x1FFF6B81),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xB312121D),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x1FFFFFFF)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final int percent = (progress * 100).round();
    return Row(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Container(
              height: 7,
              color: const Color(0x1AFFFFFF),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[
                          Color(0xFF8E8CFF),
                          Color(0xFF5EEAD4),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$percent%',
          style: const TextStyle(
            color: Color(0xFFB8B5DD),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0x2E8E8CFF)
              : const Color(0x0FFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0x778E8CFF)
                : const Color(0x14FFFFFF),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFFE9E7FF)
                    : const Color(0xFF8B8BA7),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                color: selected
                    ? const Color(0xFFB9B7FF)
                    : const Color(0xFF6C6C8C),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  final TaskItem task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        children: <Widget>[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: task.done
                    ? const LinearGradient(
                        colors: <Color>[
                          Color(0xFF8E8CFF),
                          Color(0xFF5EEAD4),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: task.done ? null : const Color(0x14FFFFFF),
                border: Border.all(
                  color: task.done
                      ? Colors.transparent
                      : const Color(0x55FFFFFF),
                  width: 1.5,
                ),
              ),
              child: task.done
                  ? const Icon(
                      CupertinoIcons.checkmark,
                      color: Colors.white,
                      size: 15,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  color: task.done
                      ? const Color(0xFF6F6F8F)
                      : const Color(0xFFF2F0FF),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: '.SF Pro Display',
                  decoration: task.done
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: const Color(0xFF6F6F8F),
                  decorationThickness: 1.5,
                  height: 1.25,
                ),
                child: Text(task.title),
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDelete,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0x12FF6B81),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                CupertinoIcons.delete,
                color: Color(0xFFFF8A9C),
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: <Color>[Color(0xFF8E8CFF), Color(0xFF6C63FF)],
                )
              : null,
          color: selected ? null : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : const Color(0x1FFFFFFF),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF9E9CC0),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0x228E8CFF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFFB9B7FF), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFF5F3FF),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF8B8BA7),
                  fontSize: 11.5,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0x148E8CFF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                CupertinoIcons.checkmark_alt_circle,
                color: Color(0xFF8E8CFF),
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF8B8BA7),
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeveloperBanner extends StatelessWidget {
  const _DeveloperBanner({required this.onCopy});

  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xA612121D),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: <Color>[Color(0xFF8E8CFF), Color(0xFF5EEAD4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                CupertinoIcons.star_fill,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Created by @farmideveloper',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFFCBC8EE),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onCopy,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x268E8CFF),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0x448E8CFF)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      CupertinoIcons.doc_on_doc,
                      color: Color(0xFFD6D4FF),
                      size: 13,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Скопировать @farmideveloper',
                      style: TextStyle(
                        color: Color(0xFFE9E7FF),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
