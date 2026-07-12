class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? roleLabel;
  final String? avatar;
  final String? bio;
  final DepartmentModel? department;
  final bool isActive;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.roleLabel,
    this.avatar,
    this.bio,
    this.department,
    this.isActive = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        roleLabel: json['role_label'] as String?,
        avatar: json['avatar'] as String?,
        bio: json['bio'] as String?,
        department: json['department'] != null
            ? DepartmentModel.fromJson(json['department'] as Map<String, dynamic>)
            : null,
        isActive: json['is_active'] as bool? ?? true,
      );

  bool get isAdmin => role == 'admin';
  bool get isLecturer => role == 'lecturer' || isAdmin;
}

class DepartmentModel {
  final int id;
  final String name;
  final String code;

  const DepartmentModel({required this.id, required this.name, required this.code});

  factory DepartmentModel.fromJson(Map<String, dynamic> json) => DepartmentModel(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String,
      );
}

class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? icon;
  final int? itemsCount;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
    this.itemsCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        id: json['id'] as int,
        name: json['name'] as String,
        slug: json['slug'] as String,
        icon: json['icon'] as String?,
        itemsCount: json['items_count'] as int?,
      );
}

class TagModel {
  final int id;
  final String name;
  final String slug;

  const TagModel({required this.id, required this.name, required this.slug});

  factory TagModel.fromJson(Map<String, dynamic> json) => TagModel(
        id: json['id'] as int,
        name: json['name'] as String,
        slug: json['slug'] as String,
      );
}

class RepositoryItemModel {
  final int id;
  final String title;
  final String slug;
  final String? abstract;
  final String? fileName;
  final int fileSize;
  final String? fileUrl;
  final int? year;
  final String visibility;
  final String status;
  final String? statusLabel;
  final int viewCount;
  final int downloadCount;
  final String? publishedAt;
  final UserModel? user;
  final CategoryModel? category;
  final List<TagModel> tags;
  final bool isFavorited;

  const RepositoryItemModel({
    required this.id,
    required this.title,
    required this.slug,
    this.abstract,
    this.fileName,
    this.fileSize = 0,
    this.fileUrl,
    this.year,
    required this.visibility,
    required this.status,
    this.statusLabel,
    this.viewCount = 0,
    this.downloadCount = 0,
    this.publishedAt,
    this.user,
    this.category,
    this.tags = const [],
    this.isFavorited = false,
  });

  factory RepositoryItemModel.fromJson(Map<String, dynamic> json) => RepositoryItemModel(
        id: json['id'] as int,
        title: json['title'] as String,
        slug: json['slug'] as String,
        abstract: json['abstract'] as String?,
        fileName: json['file_name'] as String?,
        fileSize: json['file_size'] as int? ?? 0,
        fileUrl: json['file_url'] as String?,
        year: json['year'] as int?,
        visibility: json['visibility'] as String? ?? 'public',
        status: json['status'] as String? ?? 'draft',
        statusLabel: json['status_label'] as String?,
        viewCount: json['view_count'] as int? ?? 0,
        downloadCount: json['download_count'] as int? ?? 0,
        publishedAt: json['published_at'] as String?,
        user: json['user'] != null
            ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
            : null,
        category: json['category'] != null
            ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
            : null,
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => TagModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        isFavorited: json['is_favorited'] as bool? ?? false,
      );
}

class NotificationModel {
  final int id;
  final String type;
  final String title;
  final String body;
  final String? readAt;
  final String? createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.readAt,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: json['id'] as int,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        readAt: json['read_at'] as String?,
        createdAt: json['created_at'] as String?,
      );

  bool get isRead => readAt != null;
}

class PaginatedResponse<T> {
  final List<T> data;
  final int currentPage;
  final int lastPage;

  const PaginatedResponse({
    required this.data,
    required this.currentPage,
    required this.lastPage,
  });
}
