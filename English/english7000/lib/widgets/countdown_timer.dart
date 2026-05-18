import 'package:flutter/material.dart';

class CountdownTimer extends StatefulWidget {
  final int durationSeconds;
  final VoidCallback onTimeUp;
  final Color color;

  const CountdownTimer({
    super.key,
    required this.durationSeconds,
    required this.onTimeUp,
    this.color = Colors.blue,
  });

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.durationSeconds),
    );
    _controller.reverse(from: 1.0);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        widget.onTimeUp();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Reset and start the timer again (call when moving to next question).
  void reset() {
    _controller.reverse(from: 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final remaining = (_controller.value * widget.durationSeconds).ceil();
        final isUrgent = remaining <= 3;

        return SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: _controller.value,
                strokeWidth: 5,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                  isUrgent ? Colors.red : widget.color,
                ),
              ),
              Text(
                '$remaining',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isUrgent ? Colors.red : widget.color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
