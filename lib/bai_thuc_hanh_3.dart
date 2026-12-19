import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => ContainerDimensionController(),
      child: const Lab3App(),
    ),
  );
}

// Controller quản lý trạng thái kích thước bằng Provider (ChangeNotifier)
class ContainerDimensionController extends ChangeNotifier {
  double _radius = 50.0;

  double get radius => _radius;

  void updateRadius(double newRadius) {
    _radius = newRadius;
    notifyListeners();
  }
}

class Lab3App extends StatelessWidget {
  const Lab3App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bài thực hành 3',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const Page1(),
        '/second': (context) => const Page2(),
        '/third': (context) => const Page3(),
      },
    );
  }
}

// PAGE 1: Trang khởi đầu + Điều khiển bán kính với Provider & Validation
class Page1 extends StatefulWidget {
  const Page1({super.key});

  @override
  State<Page1> createState() => _Page1State();
}

class _Page1State extends State<Page1> {
  final TextEditingController _radiusController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _radiusController.dispose();
    super.dispose();
  }

  void _handleUpdate(BuildContext context) {
    final rawText = _radiusController.text.trim();
    final value = double.tryParse(rawText);

    if (value == null || value < 10 || value > 200) {
      setState(() {
        _errorText = 'Vui lòng nhập bán kính hợp lệ từ 10 đến 200 pixel!';
      });
      return;
    }

    setState(() {
      _errorText = null;
    });
    context.read<ContainerDimensionController>().updateRadius(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Page 1 - Provider & Routes',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Thay đổi kích thước hình tròn (10 - 200 px)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Lắng nghe thay đổi bán kính thời gian thực bằng Consumer
            SizedBox(
              height: 220,
              child: Center(
                child: Consumer<ContainerDimensionController>(
                  builder: (context, controller, child) {
                    return Container(
                      width: controller.radius * 2,
                      height: controller.radius * 2,
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.blue, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'r = ${controller.radius.toInt()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Ô nhập số có bộ lọc chỉ nhận 0-9 và hiển thị lỗi đỏ
            TextField(
              controller: _radiusController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                labelText: 'Nhập bán kính mới (10 - 200)',
                hintText: 'Ví dụ: 80',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.circle_outlined),
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => _handleUpdate(context),
                icon: const Icon(Icons.refresh),
                label: const Text(
                  'Cập nhật',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Chuyển sang Page 2 bằng pushNamed('/second')
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/second');
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Đi tới Page 2 (pushNamed)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// PAGE 2: Trang trung gian
class Page2 extends StatelessWidget {
  const Page2({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = context.watch<ContainerDimensionController>().radius;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Page 2 - Trang trung gian',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.teal,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.layers, size: 80, color: Colors.teal),
              const SizedBox(height: 16),
              Text(
                'Bán kính hiện tại từ Provider: ${radius.toInt()} px',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              // Chuyển từ Page 2 sang Page 3 bằng Navigator.push(MaterialPageRoute)
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const Page3()),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Đi tới Page 3 (MaterialPageRoute)'),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Quay lại Page 1'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// PAGE 3: Trang cuối
class Page3 extends StatelessWidget {
  const Page3({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = context.watch<ContainerDimensionController>().radius;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Page 3 - Trang cuối',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.flag, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text(
                'Đã tới Page 3!\nBán kính đồng bộ: ${radius.toInt()} px',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              // Quay về trang trước bằng Navigator.pop(context)
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.undo),
                  label: const Text('Quay lại (Navigator.pop)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

