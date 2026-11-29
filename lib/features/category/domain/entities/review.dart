class Review {
  /// ID ulasan di server (null untuk data mock lama).
  final String? id;

  /// ID akun penulis — dipakai untuk menampilkan aksi hapus milik sendiri.
  final String? userId;
  final String userName;
  final double rating;
  final DateTime createdAt;
  final String comment;

  /// URL foto lampiran ulasan.
  final List<String> photoUrls;
  final bool edited;

  const Review({
    required this.userName,
    required this.rating,
    required this.createdAt,
    required this.comment,
    this.id,
    this.userId,
    this.photoUrls = const [],
    this.edited = false,
  });
}
