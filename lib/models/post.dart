class Post {
  final int userId;
  final int id;
  final String title;
  final String body;

  const Post({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      userId: (json['userId'] ?? 0) as int,
      id: (json['id'] ?? 0) as int,
      title: (json['title'] ?? '') as String,
      body: (json['body'] ?? '') as String,
    );
  }
}
