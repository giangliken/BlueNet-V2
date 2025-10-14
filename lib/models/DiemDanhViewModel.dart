class DiemDanh {
  final DateTime ngay;
  final String code;
  final String? ghiChu;
  final String trangThai;
  final DateTime? thoiGian;
  final double? latitude;
  final double? longitude;
  final String? ghiChuChiTiet;

  DiemDanh({
    required this.ngay,
    required this.code,
    this.ghiChu,
    required this.trangThai,
    this.thoiGian,
    this.latitude,
    this.longitude,
    this.ghiChuChiTiet,
  });

  factory DiemDanh.fromJson(Map<String, dynamic> json) {
    return DiemDanh(
      ngay: DateTime.parse(json['ngay']),
      code: json['code'] ?? '',
      ghiChu: json['ghiChu'],
      trangThai: json['trangThai'] ?? '',
      thoiGian:
      json['thoiGian'] != null ? DateTime.parse(json['thoiGian']) : null,
      latitude: (json['latitude'] != null)
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: (json['longitude'] != null)
          ? (json['longitude'] as num).toDouble()
          : null,
      ghiChuChiTiet: json['ghiChuChiTiet'],
    );
  }
}

class DiemDanhResponse {
  final bool result;
  final int code;
  final String message;
  final int tongSoBuoi;
  final List<DiemDanh> data;

  DiemDanhResponse({
    required this.result,
    required this.code,
    required this.message,
    required this.tongSoBuoi,
    required this.data,
  });

  factory DiemDanhResponse.fromJson(Map<String, dynamic> json) {
    return DiemDanhResponse(
      result: json['result'],
      code: json['code'],
      message: json['message'] ?? '',
      tongSoBuoi: json['tongSoBuoi'] ?? 0,
      data: (json['data'] as List)
          .map((e) => DiemDanh.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
