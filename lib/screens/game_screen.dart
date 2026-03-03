import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// Import các file khác trong project
import '../services/firebase_service.dart';

class EndlessRageGame extends StatefulWidget {
  const EndlessRageGame({super.key});

  @override
  State<EndlessRageGame> createState() => _EndlessRageGameState();
}

class _EndlessRageGameState extends State<EndlessRageGame> {
  // --- BIẾN QUẢN LÝ GAME ---
  List<int> _numbers = [];
  int _currentNumberToFind = 1;

  int _currentLevel = 0;
  int _cols = 2;
  int _rows = 2;
  int _totalNumbers = 4;

  // --- BIẾN QUẢN LÝ THỜI GIAN ---
  Timer? _timer;
  int _maxTimeMs = 0;
  final ValueNotifier<int> _timeLeftMs = ValueNotifier<int>(0);

  // Trạng thái đang xem quảng cáo
  bool _isWatchingAd = false;

  // Khởi tạo Firebase Service
  final FirebaseService _firebaseService = FirebaseService();

  @override
  void initState() {
    super.initState();
    _startGlobalGame();
  }

  // Khởi động game từ Level 1
  void _startGlobalGame() {
    _timer?.cancel();
    _currentLevel = 0;
    _setupLevelGrid();
    _startLevelTimer();
  }

  // Setup lưới cho Level hiện tại
  void _setupLevelGrid() {
    setState(() {
      _cols = (_currentLevel ~/ 2) + 2;
      _rows = ((_currentLevel + 1) ~/ 2) + 2;
      _totalNumbers = _cols * _rows;
      _numbers = List.generate(_totalNumbers, (index) => index + 1)..shuffle();
      _currentNumberToFind = 1;
    });
  }

  // Chạy đồng hồ đếm ngược
  void _startLevelTimer({bool isRevive = false}) {
    _timer?.cancel();

    // Mỗi ô cho 1.5 giây + 1 giây mặc định
    if (!isRevive) {
      _maxTimeMs = (_totalNumbers * 1500) + 1000;
    } else {
      // Hồi sinh thì cho lại 70% thời gian tối đa
      _maxTimeMs = ((_totalNumbers * 1500) + 1000) * 7 ~/ 10;
    }

    _timeLeftMs.value = _maxTimeMs;

    // Chạy timer mỗi 50 mili-giây
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_timeLeftMs.value > 0) {
        _timeLeftMs.value -= 50;
      } else {
        // HẾT GIỜ!
        _timer?.cancel();
        _showGameOverDialog();
      }
    });
  }

  // Xử lý khi người dùng chạm vào một số
  void _onNumberTapped(int number) {
    if (number == _currentNumberToFind) {
      if (_currentNumberToFind == _totalNumbers) {
        // QUA MÀN
        _currentLevel++;
        _setupLevelGrid();
        _startLevelTimer(); // Reset lại thời gian cho màn mới
      } else {
        setState(() {
          _currentNumberToFind++;
          _numbers.shuffle();
        });
      }
    } else {
      // BẤM SAI -> Phạt trừ 2 giây
      int penalty = 2000;
      if (_timeLeftMs.value > penalty) {
        _timeLeftMs.value -= penalty;
      } else {
        _timeLeftMs.value = 0;
      }
    }
  }

  // ==========================================
  // XỬ LÝ GAME OVER & TÍCH HỢP FIREBASE
  // ==========================================
  void _showGameOverDialog() async {
    // 1. NGAY KHI GAME OVER: Lưu điểm lên Firestore
    await _firebaseService.saveHighScore(_currentLevel);

    if (!mounted) return;

    // 2. Hiện Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF203A43),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              '💀 HẾT GIỜ!',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
              textAlign: TextAlign.center,
            ),
            content: _isWatchingAd
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.amberAccent),
                      SizedBox(height: 15),
                      Text(
                        "Đang tải quảng cáo...",
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  )
                : Text(
                    'Bạn đã tạch ở LEVEL ${_currentLevel + 1}.\nĐiểm của bạn đã được lưu!',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
            actions: _isWatchingAd
                ? [] // Ẩn nút khi đang xem quảng cáo
                : [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Nút Xem Quảng Cáo Hồi Sinh
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amberAccent,
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.ondemand_video_rounded),
                          label: const Text(
                            'XEM QUẢNG CÁO HỒI SINH',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () async {
                            setDialogState(() => _isWatchingAd = true);

                            // Giả lập xem quảng cáo 2 giây
                            await Future.delayed(const Duration(seconds: 2));

                            if (mounted) {
                              setDialogState(() => _isWatchingAd = false);
                              Navigator.pop(context); // Đóng popup
                              _startLevelTimer(
                                isRevive: true,
                              ); // Chạy lại timer cho người chơi
                            }
                          },
                        ),

                        const SizedBox(height: 10),

                        // Nút Chơi lại từ đầu
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white54,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            _startGlobalGame(); // Reset về Level 1
                          },
                          child: const Text('Chơi lại từ đầu (Về Level 1)'),
                        ),
                      ],
                    ),
                  ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timeLeftMs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // --- THANH THỜI GIAN (PROGRESS BAR) ---
              ValueListenableBuilder<int>(
                valueListenable: _timeLeftMs,
                builder: (context, timeMs, child) {
                  double progress = _maxTimeMs > 0 ? timeMs / _maxTimeMs : 0;
                  Color barColor = progress > 0.25
                      ? Colors.cyanAccent
                      : Colors.redAccent;

                  return Container(
                    height: 8,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 0,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    ),
                  );
                },
              ),

              // --- HEADER INFO ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildInfoCard(
                      label: 'LEVEL ${_currentLevel + 1}',
                      value: '$_currentNumberToFind/$_totalNumbers',
                      color: Colors.amberAccent,
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _timeLeftMs,
                      builder: (context, timeMs, child) {
                        String secondsStr = (timeMs / 1000).toStringAsFixed(1);
                        return _buildInfoCard(
                          label: 'THỜI GIAN',
                          value: '${secondsStr}s',
                          color: timeMs > (_maxTimeMs * 0.25)
                              ? Colors.cyanAccent
                              : Colors.redAccent,
                        );
                      },
                    ),
                  ],
                ),
              ),

              // --- GRID TRUNG TÂM ---
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double itemSize = min(
                          constraints.maxWidth / _cols,
                          constraints.maxHeight / _rows,
                        );
                        final double gridWidth = itemSize * _cols;
                        final double gridHeight = itemSize * _rows;

                        return SizedBox(
                          width: gridWidth,
                          height: gridHeight,
                          child: Stack(
                            children: List.generate(_totalNumbers, (index) {
                              final number = index + 1;
                              final currentIndexInList = _numbers.indexOf(
                                number,
                              );
                              final row = currentIndexInList ~/ _cols;
                              final col = currentIndexInList % _cols;
                              final isFound = number < _currentNumberToFind;

                              return AnimatedPositioned(
                                key: ValueKey(number),
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeInOut,
                                left: col * itemSize,
                                top: row * itemSize,
                                width: itemSize,
                                height: itemSize,
                                child: Padding(
                                  padding: const EdgeInsets.all(2.0),
                                  child: GestureDetector(
                                    onTap: isFound
                                        ? null
                                        : () => _onNumberTapped(number),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isFound
                                            ? Colors.transparent
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: isFound
                                            ? []
                                            : [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(0.3),
                                                  blurRadius: 4,
                                                  offset: const Offset(2, 2),
                                                ),
                                              ],
                                      ),
                                      alignment: Alignment.center,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          isFound ? '' : '$number',
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF0F2027),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
