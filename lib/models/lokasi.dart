class Lokasi {
  final int id;
  final String namaLokasi;

  Lokasi({
    required this.id,
    required this.namaLokasi,
  });

  factory Lokasi.fromJson(Map<String, dynamic> json) {
    return Lokasi(
      id: json['id'] as int,
      namaLokasi: json['nama_lokasi'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_lokasi': namaLokasi,
    };
  }
}