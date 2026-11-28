enum Condition { fair, good, likeNew }

extension ConditionLabel on Condition {
  String get label => switch (this) {
    Condition.fair => 'Fair',
    Condition.good => 'Good',
    Condition.likeNew => 'Like New',
  };
}

class Listing {
  final String id;
  final String icon; // key into categoryMesh
  final String title;
  final int price;
  final Condition condition;
  final String zone;
  final String tag;
  final bool trades;
  final String description;
  final String sellerId;

  factory Listing.fromJson(Map<String, dynamic> v) => Listing(
    id: v['id'],
    icon: v['icon'],
    title: v['title'],
    price: v['price'],
    condition: Condition.values.byName(v['condition']),
    zone: v['zone'],
    tag: v['tag'],
    trades: v['trades'],
    description: v['description'],
    sellerId: v['sellerId'],
    universityId: v['universityId'],
    images: (v['images'] as List?)?.cast<String>() ?? const [],
    imagePaths: (v['imagePaths'] as List?)?.cast<String>() ?? const [],
    status: v['status'],
    createdAt: DateTime.tryParse(v['createdAt'] as String? ?? ''),
    leaseStart: DateTime.tryParse(v['leaseStart'] as String? ?? ''),
    leaseEnd: DateTime.tryParse(v['leaseEnd'] as String? ?? ''),
    bedrooms: v['bedrooms'] as int?,
    furnished: v['furnished'] as bool? ?? false,
  );
  final String universityId;

  /// Sublease facts; price is then the monthly rent and zone the apartment.
  final DateTime? leaseStart, leaseEnd;
  final int? bedrooms;
  final bool furnished;
  bool get isSublease => tag == 'Sublease';

  /// "Jan 12 – May 10 · 2 bd · Furnished" for subleases, else null.
  String? get leaseSummary {
    final start = leaseStart, end = leaseEnd;
    if (!isSublease || start == null || end == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    String day(DateTime d) => '${months[d.month - 1]} ${d.day}';
    return [
      '${day(start)} – ${day(end)}',
      if (bedrooms != null) bedrooms == 0 ? 'Studio' : '$bedrooms bd',
      if (furnished) 'Furnished',
    ].join(' · ');
  }

  /// All photos, cover first.
  final List<String> images;

  /// The storage path behind each of [images], same order. Editing must
  /// resend these, not the signed display URL, which the server rejects
  /// and which expires anyway. Empty when [images] already are raw paths
  /// or asset paths (the demo repository never resolves them).
  final List<String> imagePaths;
  final String status;

  /// When it was posted; null for listings saved before this was tracked.
  final DateTime? createdAt;

  /// Convenience getter: first photo if any exist, otherwise null.
  String? get imageSource => images.firstOrNull;

  const Listing({
    required this.id,
    this.universityId = '',
    this.images = const [],
    this.imagePaths = const [],
    this.status = 'available',
    this.createdAt,
    this.leaseStart,
    this.leaseEnd,
    this.bedrooms,
    this.furnished = false,
    required this.icon,
    required this.title,
    required this.price,
    required this.condition,
    required this.zone,
    required this.tag,
    required this.trades,
    required this.description,
    required this.sellerId,
  });
}

class Profile {
  final String id;
  final String name;
  final String initials;
  final String school;

  const Profile({
    required this.id,
    required this.name,
    required this.initials,
    required this.school,
  });
}

extension ListingJson on Listing {
  Map<String, dynamic> toJson() => {
    'id': id,
    'icon': icon,
    'title': title,
    'price': price,
    'condition': condition.name,
    'zone': zone,
    'tag': tag,
    'trades': trades,
    'description': description,
    'sellerId': sellerId,
    'universityId': universityId,
    'imageSource': imageSource,
    'images': images,
    'imagePaths': imagePaths,
    'status': status,
    'createdAt': createdAt?.toIso8601String(),
    'leaseStart': leaseStart?.toIso8601String(),
    'leaseEnd': leaseEnd?.toIso8601String(),
    'bedrooms': bedrooms,
    'furnished': furnished,
  };
  Listing copyWith({String? status}) =>
      Listing.fromJson({...toJson(), 'status': status ?? this.status});
}

/// An open report in the moderator queue (admin_open_reports).
class AdminReport {
  final String id;
  final String reason;
  final String? notes;
  final DateTime? createdAt;
  final String reporterName;
  final String reportedUserId;
  final String reportedUserName;
  final String reportedUserState;
  final int openReportsOnUser;
  final String? listingId;
  final String? listingTitle;
  final bool listingHidden;

  const AdminReport({
    required this.id,
    required this.reason,
    this.notes,
    this.createdAt,
    required this.reporterName,
    required this.reportedUserId,
    required this.reportedUserName,
    required this.reportedUserState,
    required this.openReportsOnUser,
    this.listingId,
    this.listingTitle,
    this.listingHidden = false,
  });

  factory AdminReport.fromJson(Map<String, dynamic> v) => AdminReport(
    id: v['id'] as String,
    reason: v['reason'] as String,
    notes: v['notes'] as String?,
    createdAt: DateTime.tryParse(v['created_at'] as String? ?? ''),
    reporterName: v['reporter_name'] as String? ?? 'Student',
    reportedUserId: v['reported_user_id'] as String,
    reportedUserName: v['reported_user_name'] as String? ?? 'Student',
    reportedUserState: v['reported_user_state'] as String? ?? 'active',
    openReportsOnUser: (v['open_reports_on_user'] as num?)?.toInt() ?? 1,
    listingId: v['listing_id'] as String?,
    listingTitle: v['listing_title'] as String?,
    listingHidden: v['listing_hidden'] as bool? ?? false,
  );
}

enum OfferStatus { pending, accepted, declined, expired }

enum MessageFrom { me, them }

sealed class ChatMessage {
  final String id;
  const ChatMessage(this.id);
}

class TextMessage extends ChatMessage {
  final MessageFrom from;
  final String body;
  const TextMessage(super.id, this.from, this.body);
}

class SystemMessage extends ChatMessage {
  final String body;
  const SystemMessage(super.id, this.body);
}

class OfferMessage extends ChatMessage {
  final MessageFrom from;
  final int amount;
  final String listingId;
  final OfferStatus status;

  /// Server deadline for answering; null when unknown (e.g. demo offers).
  final DateTime? expiresAt;
  const OfferMessage(
    super.id,
    this.from,
    this.amount,
    this.listingId,
    this.status, {
    this.expiresAt,
  });

  /// Still pending on the server, but past its deadline: it can no longer
  /// be accepted, and nothing on the server flips its status yet.
  bool get isExpired =>
      status == OfferStatus.pending &&
      expiresAt != null &&
      !expiresAt!.isAfter(DateTime.now());

  OfferMessage copyWith({OfferStatus? status}) => OfferMessage(
    id,
    from,
    amount,
    listingId,
    status ?? this.status,
    expiresAt: expiresAt,
  );
}

class Conversation {
  final String id;
  final String sellerId;
  final String listingId;
  final bool unread;
  final List<ChatMessage> messages;

  /// Last message or offer; null when unknown.
  final DateTime? updatedAt;

  const Conversation({
    required this.id,
    required this.sellerId,
    required this.listingId,
    required this.unread,
    required this.messages,
    this.updatedAt,
  });

  factory Conversation.fromJson(Map<String, dynamic> v) => Conversation(
    id: v['id'],
    sellerId: v['sellerId'],
    listingId: v['listingId'],
    unread: v['unread'],
    updatedAt: DateTime.tryParse(v['updatedAt'] as String? ?? ''),
    messages: (v['messages'] as List)
        .map(
          (m) => switch (m['type']) {
            'offer' => OfferMessage(
              m['id'],
              MessageFrom.values.byName(m['from']),
              m['amount'],
              m['listingId'],
              OfferStatus.values.byName(m['status']),
            ),
            'text' => TextMessage(
              m['id'],
              MessageFrom.values.byName(m['from']),
              m['body'],
            ),
            _ => SystemMessage(m['id'], m['body']),
          },
        )
        .toList(),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'sellerId': sellerId,
    'listingId': listingId,
    'unread': unread,
    'updatedAt': updatedAt?.toIso8601String(),
    'messages': messages
        .map(
          (m) => switch (m) {
            OfferMessage() => {
              'type': 'offer',
              'id': m.id,
              'from': m.from.name,
              'amount': m.amount,
              'listingId': m.listingId,
              'status': m.status.name,
            },
            TextMessage() => {
              'type': 'text',
              'id': m.id,
              'from': m.from.name,
              'body': m.body,
            },
            SystemMessage() => {'type': 'system', 'id': m.id, 'body': m.body},
          },
        )
        .toList(),
  };

  Conversation copyWith({List<ChatMessage>? messages, DateTime? updatedAt}) =>
      Conversation(
        id: id,
        sellerId: sellerId,
        listingId: listingId,
        unread: unread,
        messages: messages ?? this.messages,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
