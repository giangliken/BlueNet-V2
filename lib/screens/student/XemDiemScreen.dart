import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../config.dart';
import '../../models/SinhVienViewModel/DiemMonHocViewModel.dart';

class XemDiemScreen extends StatefulWidget {
  final String mssv;
  final String token;

  const XemDiemScreen({
    super.key,
    required this.mssv,
    required this.token,
  });

  @override
  State<XemDiemScreen> createState() => _XemDiemScreenState();
}

class _XemDiemScreenState extends State<XemDiemScreen> with SingleTickerProviderStateMixin {
  late Future<DiemSinhVienResponse> _futureDiem;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _futureDiem = fetchDiemSinhVien(widget.mssv, widget.token);
    _tabController = TabController(length: 2, vsync: this);
  }

  //Hàm lấy dữ liệu về điểm của sinh viên
  Future<DiemSinhVienResponse> fetchDiemSinhVien(String mssv, String token) async {
    final dio = Dio();
    final response = await dio.get(
      '${AppConfig.apiBaseUrl}/api/diemsinhvien/$mssv',
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    if (response.statusCode == 200) {
      return DiemSinhVienResponse.fromJson(response.data);
    } else {
      throw Exception('Lỗi load điểm: ${response.statusCode}');
    }
  }

  // Tìm tổng kết cho học kỳ
  TichLuyHocKyViewModel? findTichLuyForHocKy(String tenHocKy, List<TichLuyHocKyViewModel> tichLuyList) {
    return tichLuyList.firstWhere(
          (e) => e.tenHocKy == tenHocKy,
      orElse: () => TichLuyHocKyViewModel(
        tenHocKy: "",
        diemTBHocKy: 0,
        diemTBTichLuy: 0,
        tinChiDat: 0,
        tongTinChiTichLuy: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text("Điểm"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _futureDiem = fetchDiemSinhVien(widget.mssv, widget.token);
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.blue,
              labelColor: Colors.blue,
              unselectedLabelColor: Colors.black54,
              tabs: const [
                Tab(text: 'Điểm học kỳ'),
                Tab(text: 'Tất cả học kỳ'),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: Colors.white,
              child: FutureBuilder<DiemSinhVienResponse>(
                future: _futureDiem,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/no-data.png',
                            width: 120,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Bạn chưa có dữ liệu về điểm',
                            style: TextStyle(fontSize: 16, color: Colors.black),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Hãy thường xuyên vào kiểm tra nhé',
                            style: TextStyle(fontSize: 14, color: Colors.black),
                            textAlign: TextAlign.center,
                          ),
                          // const SizedBox(height: 4),
                          // Text(
                          //   '${snapshot.error}',
                          //   style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                          //   textAlign: TextAlign.center,
                          // ),
                        ],
                      ),
                    );
                  }
                  final data = snapshot.data;
                  if (data == null || !data.result || data.data.isEmpty) {
                    return const Center(child: Text("Không có dữ liệu điểm!"));
                  }

                  final latestHocKy = data.data[0];
                  final diemList = latestHocKy.diems;
                  final tichLuy = findTichLuyForHocKy(latestHocKy.tenHocKy, data.tichLuyList);

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: Điểm học kỳ mới nhất
                      SingleChildScrollView(
                        child: Container(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(0),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                    latestHocKy.tenHocKy,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 0),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Table(
                                    columnWidths: const {
                                      0: FlexColumnWidth(2.5),
                                      1: FlexColumnWidth(1),
                                      2: FlexColumnWidth(1),
                                      3: FlexColumnWidth(1),
                                      4: FlexColumnWidth(1.3),
                                      5: FlexColumnWidth(1),
                                      6: FlexColumnWidth(1),
                                      7: FlexColumnWidth(1.2),
                                    },
                                    border: TableBorder(
                                      horizontalInside: BorderSide(color: Colors.grey),
                                    ),
                                    children: [
                                      const TableRow(
                                        children: [
                                          SizedBox(),
                                          Center(child: Text("TC", style: TextStyle(fontWeight: FontWeight.bold))),
                                          Center(child: Text("KT", style: TextStyle(fontWeight: FontWeight.bold))),
                                          Center(child: Text("Điểm thi", style: TextStyle(fontWeight: FontWeight.bold))),
                                          Center(child: Text("Hệ 10", style: TextStyle(fontWeight: FontWeight.bold))),
                                          Center(child: Text("Hệ 4", style: TextStyle(fontWeight: FontWeight.bold))),
                                          Center(child: Text("Điểm chữ", style: TextStyle(fontWeight: FontWeight.bold))),
                                        ],
                                      ),

                                      ...diemList.map<TableRow>((d) {
                                        return TableRow(
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                              child: Text(
                                                d.tenMonHoc,
                                                style: const TextStyle(fontWeight: FontWeight.w500),
                                              ),
                                            ),
                                            Center(child: Text('${d.soTinChi}')),
                                            Center(child: Text('${d.diemChuyenCan}')), // Điểm chuyên cần
                                            Center(child: Text('${d.diemCuoiKy}')),    // Điểm thi
                                            Center(child: Text('${d.diemTongKet}')),  // Hệ 10
                                            Center(child: Text('${d.diemHe4}')),      // Hệ 4
                                            Center(child: Text('${d.diemChu}')),      // Điểm chữ
                                          ],
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Tổng kết học kỳ
                                Container(
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Điểm trung bình học kỳ hệ 4:  ${tichLuy?.diemTBHocKy ?? '-'}"),
                                      Text("Điểm trung bình tích lũy (hệ 4):  ${tichLuy?.diemTBTichLuy ?? '-'}"),
                                      Text("Số tín chỉ đạt:  ${tichLuy?.tinChiDat ?? '-'}"),
                                      Text("Số tín chỉ tích lũy:  ${tichLuy?.tongTinChiTichLuy ?? '-'}"),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 12.0, bottom: 8),
                                  child: GestureDetector(
                                    onTap: () => _tabController.animateTo(1),
                                    child: const Text(
                                      "Xem tất cả học kỳ >>",
                                      style: TextStyle(
                                        color: Colors.blue,
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        color: Colors.white,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: data.data.length,
                          itemBuilder: (context, idx) {
                            final hocKy = data.data[idx];
                            final tichLuyK = findTichLuyForHocKy(hocKy.tenHocKy, data.tichLuyList);
                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hocKy.tenHocKy,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    Table(
                                      columnWidths: const {
                                        0: FlexColumnWidth(2.5),
                                        1: FlexColumnWidth(1),
                                        2: FlexColumnWidth(1),
                                        3: FlexColumnWidth(1),
                                        4: FlexColumnWidth(1.3),
                                        5: FlexColumnWidth(1),
                                        6: FlexColumnWidth(1),
                                        7: FlexColumnWidth(1.2),
                                      },
                                      border: TableBorder.all(color: Colors.white),
                                      children: [
                                        const TableRow(
                                          children: [
                                            SizedBox(),
                                            Center(child: Text("TC", style: TextStyle(fontWeight: FontWeight.bold))),
                                            Center(child: Text("KT", style: TextStyle(fontWeight: FontWeight.bold))),
                                            Center(child: Text("Điểm thi", style: TextStyle(fontWeight: FontWeight.bold))),
                                            Center(child: Text("Hệ 10", style: TextStyle(fontWeight: FontWeight.bold))),
                                            Center(child: Text("Hệ 4", style: TextStyle(fontWeight: FontWeight.bold))),
                                            Center(child: Text("Điểm chữ", style: TextStyle(fontWeight: FontWeight.bold))),
                                          ],
                                        ),
                                        ...hocKy.diems.map<TableRow>((d) {
                                          return TableRow(
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                                child: Text(
                                                  d.tenMonHoc,
                                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                                ),
                                              ),
                                              Center(child: Text('${d.soTinChi}')),
                                              Center(child: Text('${d.diemChuyenCan}')),
                                              Center(child: Text('${d.diemCuoiKy}')),
                                              Center(child: Text('${d.diemTongKet}')),
                                              Center(child: Text('${d.diemHe4}')),
                                              Center(child: Text('${d.diemChu}')),
                                            ],
                                          );
                                        }).toList(),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(child: Text("TB học kỳ hệ 4: ${tichLuyK?.diemTBHocKy ?? '-'}")),
                                        Expanded(child: Text("Tích lũy: ${tichLuyK?.diemTBTichLuy ?? '-'}")),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Expanded(child: Text("TC đạt: ${tichLuyK?.tinChiDat ?? '-'}")),
                                        Expanded(child: Text("TC tích lũy: ${tichLuyK?.tongTinChiTichLuy ?? '-'}")),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
