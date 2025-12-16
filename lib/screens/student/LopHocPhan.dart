import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../config.dart';
import '../../models/SinhVienViewModel/LopHocPhanViewModel.dart';
import '../../services/network.dart';
import 'BuoiDiemDanhScreen.dart';

class LopHocPhanScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const LopHocPhanScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<LopHocPhanScreen> createState() => _LopHocPhanScreenState();
}

class _LopHocPhanScreenState extends State<LopHocPhanScreen> {
  late Future<List<HocKy>> _futureLopHocPhan;

  @override
  void initState() {
    super.initState();
    String mssv = widget.userData['mssv'] ?? '';
    String token = widget.userData['accessToken'] ?? '';
    _futureLopHocPhan = fetchLopHocPhan(mssv, token);
  }

  //Hàm lấy danh sách các lớp học phần của sinh viên
  Future<List<HocKy>> fetchLopHocPhan(String mssv, String token) async {
    try {
      final url = '${AppConfig.apiBaseUrl}/api/lophocphansinhvien/$mssv';

      final response = await dio.get(
        url,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200) {
        final parsed = LopHocPhanResponse.fromJson(response.data);
        return parsed.data;
      } else {
        throw Exception('Lỗi API: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return [];
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('Timeout! Server không phản hồi trong 10s');
      } else if (e.type == DioExceptionType.badResponse) {
        throw Exception('Server trả lỗi: ${e.response?.statusCode}');
      } else {
        throw Exception('Lỗi không xác định: ${e.message}');
      }
    } catch (e) {
      throw Exception('Lỗi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lớp học phần',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: FutureBuilder<List<HocKy>>(
        future: _futureLopHocPhan,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Lỗi: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }
          final data = snapshot.data!;
          if (data.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/no-data.png', width: 100),
                  const SizedBox(height: 16),
                  const Text(
                    'Không có lớp học phần',
                    style: TextStyle(fontSize: 16, color: Colors.black),
                  ),
                ],
              ),
            );
          }

          final tabs = <Tab>[
            const Tab(text: 'Tất cả'),
            ...data.map((hk) => Tab(text: hk.tenHocKy)).toList(),
          ];
          final tabViews = <Widget>[
            _buildAllTab(data),
            ...data.map((hk) => _buildHocKyTab(hk)).toList(),
          ];

          return DefaultTabController(
            length: tabs.length,
            child: Column(
              children: [
                TabBar(
                  isScrollable: true,
                  labelColor: Colors.blue,
                  unselectedLabelColor: Colors.black,
                  tabs: tabs,
                ),
                Expanded(
                  child: TabBarView(children: tabViews),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAllTab(List<HocKy> hocKys) {
    return RefreshIndicator(
      onRefresh: () async {
        String mssv = widget.userData['mssv'] ?? '';
        String token = widget.userData['accessToken'] ?? '';
        setState(() {
          _futureLopHocPhan = fetchLopHocPhan(mssv, token);
        });
        await _futureLopHocPhan;
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: hocKys.length,
        itemBuilder: (context, index) {
          final hk = hocKys[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hk.tenHocKy,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue),
              ),
              const SizedBox(height: 8),
              ...hk.danhSachMon.map((mon) => _buildMonHocCard(mon)).toList(),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHocKyTab(HocKy hk) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: hk.danhSachMon.map((mon) => _buildMonHocCard(mon)).toList(),
    );
  }

  Widget _buildMonHocCard(MonHoc mon) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: ListTile(
        title: Text(
          '${mon.tenMonHoc} (${mon.maMonHoc})',
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 2, // Giới hạn tên môn 2 dòng cho gọn
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0), // Cách title ra một chút
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Expanded: Phần này sẽ tự co giãn nếu text quá dài
              Expanded(
                child: Text(
                  'Mã LHP: ${mon.maLopHocPhan}',
                  style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  maxLines: 1, // Chỉ hiện 1 dòng
                  overflow: TextOverflow.ellipsis, // Dài quá thì hiện dấu ...
                ),
              ),
              const SizedBox(width: 8), // Khoảng cách an toàn giữa Mã LHP và STC
              // Text STC: Luôn hiển thị đầy đủ
              Text(
                'STC: ${mon.soTinChi}',
                style: TextStyle(fontSize: 13, color: Colors.grey[700]),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BuoiDiemDanhScreen(
                userData: widget.userData,
                lopHocPhanId: mon.lopHocPhanId,
                tenMonHoc: mon.tenMonHoc,
                maLopHocPhan: mon.maLopHocPhan,
              ),
            ),
          );
        },
      ),
    );
  }
}
