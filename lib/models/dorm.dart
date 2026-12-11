enum RoomStatus { available, limited, full }

class Room {
  final String id; // Supabase row id ('' for local/demo rooms)
  final String name;
  final String capacityLabel; // e.g. "4 pax Bedspace", "Solo Room"
  final int price;
  final int availableSlots;
  final int totalSlots;
  final RoomStatus status;

  const Room({
    this.id = '',
    required this.name,
    required this.capacityLabel,
    required this.price,
    required this.availableSlots,
    required this.totalSlots,
    required this.status,
  });

  Room copyWith({
    String? id,
    String? name,
    String? capacityLabel,
    int? price,
    int? availableSlots,
    int? totalSlots,
    RoomStatus? status,
  }) {
    return Room(
      id: id ?? this.id,
      name: name ?? this.name,
      capacityLabel: capacityLabel ?? this.capacityLabel,
      price: price ?? this.price,
      availableSlots: availableSlots ?? this.availableSlots,
      totalSlots: totalSlots ?? this.totalSlots,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'capacityLabel': capacityLabel,
        'price': price,
        'availableSlots': availableSlots,
        'totalSlots': totalSlots,
        'status': status.name,
      };

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'] as String? ?? '',
      name: json['name'] as String,
      capacityLabel: json['capacityLabel'] as String,
      price: json['price'] as int,
      availableSlots: json['availableSlots'] as int,
      totalSlots: json['totalSlots'] as int,
      status: RoomStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => RoomStatus.available,
      ),
    );
  }

  /// Builds a Room from a Supabase `rooms` row (snake_case columns).
  factory Room.fromRow(Map<String, dynamic> row) {
    return Room(
      id: row['id'] as String,
      name: row['name'] as String,
      capacityLabel: row['capacity_label'] as String,
      price: (row['price'] as num).toInt(),
      availableSlots: (row['available_slots'] as num).toInt(),
      totalSlots: (row['total_slots'] as num).toInt(),
      status: RoomStatus.values.firstWhere(
        (value) => value.name == row['status'],
        orElse: () => RoomStatus.available,
      ),
    );
  }

  /// Column map for inserting/updating a Supabase `rooms` row.
  Map<String, dynamic> toRow(String dormId) => {
        'dorm_id': dormId,
        'name': name,
        'capacity_label': capacityLabel,
        'price': price,
        'available_slots': availableSlots,
        'total_slots': totalSlots,
        'status': status.name,
      };

  String get badgeLabel {
    if (status == RoomStatus.full) return 'Full';
    return totalSlots > 1 ? '$availableSlots/$totalSlots Available' : 'Available';
  }
}

class Dorm {
  final String id; // Supabase row id ('' for local/demo dorms)
  final String ownerId; // Supabase owner profile id ('' if none)
  final String name;
  final String address;
  final int price; // pesos per month
  final String roomType;
  final String? image; // asset path, optional
  final String description;
  final int slotsAvailable;
  final String hostName;
  final bool isVerifiedHost;
  final List<String> inclusions;
  final List<Room> rooms;
  final double latitude;
  final double longitude;

  const Dorm({
    this.id = '',
    this.ownerId = '',
    required this.name,
    required this.address,
    required this.price,
    required this.roomType,
    this.image,
    this.description = '',
    this.slotsAvailable = 0,
    this.hostName = 'Dorm Owner',
    this.isVerifiedHost = false,
    this.inclusions = const [],
    this.rooms = const [],
    this.latitude = 13.7586,
    this.longitude = 121.0515,
  });

  /// Stable key for saved lists etc. Falls back to the name for local dorms.
  String get key => id.isNotEmpty ? id : name;

  Dorm copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? address,
    int? price,
    String? roomType,
    String? image,
    String? description,
    int? slotsAvailable,
    String? hostName,
    bool? isVerifiedHost,
    List<String>? inclusions,
    List<Room>? rooms,
    double? latitude,
    double? longitude,
  }) {
    return Dorm(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      price: price ?? this.price,
      roomType: roomType ?? this.roomType,
      image: image ?? this.image,
      description: description ?? this.description,
      slotsAvailable: slotsAvailable ?? this.slotsAvailable,
      hostName: hostName ?? this.hostName,
      isVerifiedHost: isVerifiedHost ?? this.isVerifiedHost,
      inclusions: inclusions ?? this.inclusions,
      rooms: rooms ?? this.rooms,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'name': name,
        'address': address,
        'price': price,
        'roomType': roomType,
        'image': image,
        'description': description,
        'slotsAvailable': slotsAvailable,
        'hostName': hostName,
        'isVerifiedHost': isVerifiedHost,
        'inclusions': inclusions,
        'rooms': rooms.map((room) => room.toJson()).toList(),
        'latitude': latitude,
        'longitude': longitude,
      };

  factory Dorm.fromJson(Map<String, dynamic> json) {
    return Dorm(
      id: json['id'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      name: json['name'] as String,
      address: json['address'] as String,
      price: json['price'] as int,
      roomType: json['roomType'] as String,
      image: json['image'] as String?,
      description: json['description'] as String? ?? '',
      slotsAvailable: json['slotsAvailable'] as int? ?? 0,
      hostName: json['hostName'] as String? ?? 'Dorm Owner',
      isVerifiedHost: json['isVerifiedHost'] as bool? ?? false,
      inclusions: (json['inclusions'] as List<dynamic>?)?.cast<String>() ?? const [],
      rooms: (json['rooms'] as List<dynamic>?)
              ?.map((room) => Room.fromJson(room as Map<String, dynamic>))
              .toList() ??
          const [],
      latitude: (json['latitude'] as num?)?.toDouble() ?? 13.7586,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 121.0515,
    );
  }
}

extension DormSupabase on Dorm {
  /// Column map for inserting/updating a Supabase `dorms` row.
  Map<String, dynamic> toRow(String ownerId) => {
        'owner_id': ownerId,
        'name': name,
        'address': address,
        'price': price,
        'room_type': roomType,
        'image': image,
        'description': description,
        'host_name': hostName,
        'is_verified_host': isVerifiedHost,
        'inclusions': inclusions,
        'latitude': latitude,
        'longitude': longitude,
      };
}

/// Builds a Dorm from a Supabase `dorms` row. Pass `rooms:(*)` in the select
/// so `row['rooms']` is a list of room rows.
Dorm dormFromRow(Map<String, dynamic> row) {
  final rooms = ((row['rooms'] as List<dynamic>?) ?? const [])
      .map((r) => Room.fromRow(Map<String, dynamic>.from(r as Map)))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return Dorm(
    id: row['id'] as String,
    ownerId: row['owner_id'] as String? ?? '',
    name: row['name'] as String,
    address: row['address'] as String,
    price: (row['price'] as num).toInt(),
    roomType: row['room_type'] as String,
    image: row['image'] as String?,
    description: row['description'] as String? ?? '',
    slotsAvailable: rooms.fold<int>(0, (sum, r) => sum + r.availableSlots),
    hostName: row['host_name'] as String? ?? 'Dorm Owner',
    isVerifiedHost: row['is_verified_host'] as bool? ?? false,
    inclusions:
        ((row['inclusions'] as List<dynamic>?) ?? const []).cast<String>(),
    rooms: rooms,
    latitude: (row['latitude'] as num?)?.toDouble() ?? 13.7586,
    longitude: (row['longitude'] as num?)?.toDouble() ?? 121.0515,
  );
}

const sampleDorms = <Dorm>[
  Dorm(
    name: 'Happy House Dorm',
    address: 'Mars Street, Golden Country Homes (GCH)',
    price: 3200,
    roomType: 'Bedspace',
    image: 'assets/images/dorm1.jpg',
    description: 'A quiet dorm a short walk from BatStateU Alangilan.',
    slotsAvailable: 2,
    hostName: 'Edmar Visto',
    isVerifiedHost: true,
    inclusions: [
      'Air conditioned Rooms',
      '24/7 CCTV',
      'A quiet Study Area',
      'WIFI 150 Mbps',
    ],
    rooms: [
      Room(
        name: 'Happy House - Room 101',
        capacityLabel: '4 pax Bedspace',
        price: 3200,
        availableSlots: 1,
        totalSlots: 4,
        status: RoomStatus.available,
      ),
      Room(
        name: 'Happy House - Room 102',
        capacityLabel: '4 pax Bedspace',
        price: 3200,
        availableSlots: 1,
        totalSlots: 4,
        status: RoomStatus.limited,
      ),
      Room(
        name: 'Happy House - Room 103',
        capacityLabel: 'Solo Room',
        price: 4500,
        availableSlots: 1,
        totalSlots: 1,
        status: RoomStatus.available,
      ),
    ],
  ),
  Dorm(
    name: 'Happy House Dorm',
    address: 'Mars Street, Golden Country Homes (GCH)',
    price: 2800,
    roomType: 'Shared',
    image: 'assets/images/dorm2.jpg',
    description: 'Affordable shared rooms with a common kitchen.',
    slotsAvailable: 3,
    hostName: 'Maria Santos',
    isVerifiedHost: true,
    inclusions: [
      'Electric Fan',
      'Shared Kitchen',
      'WIFI 100 Mbps',
      'Laundry Area',
    ],
    rooms: [
      Room(
        name: 'Happy House - Room 201',
        capacityLabel: '2 pax Shared',
        price: 2800,
        availableSlots: 2,
        totalSlots: 2,
        status: RoomStatus.available,
      ),
      Room(
        name: 'Happy House - Room 202',
        capacityLabel: '3 pax Shared',
        price: 2500,
        availableSlots: 1,
        totalSlots: 3,
        status: RoomStatus.limited,
      ),
    ],
  ),
  Dorm(
    name: 'Happy House Dorm',
    address: 'Mars Street, Golden Country Homes (GCH)',
    price: 4500,
    roomType: 'Single',
    image: 'assets/images/dorm3.jpg',
    description: 'Private single rooms with your own comfort room.',
    slotsAvailable: 0,
    hostName: 'Ramon Dela Cruz',
    isVerifiedHost: false,
    inclusions: [
      'Air conditioned Rooms',
      'Private Bathroom',
      '24/7 CCTV',
      'WIFI 200 Mbps',
    ],
    rooms: [
      Room(
        name: 'Happy House - Room 301',
        capacityLabel: 'Solo Room',
        price: 4500,
        availableSlots: 0,
        totalSlots: 1,
        status: RoomStatus.full,
      ),
      Room(
        name: 'Happy House - Room 302',
        capacityLabel: 'Solo Room',
        price: 4800,
        availableSlots: 1,
        totalSlots: 1,
        status: RoomStatus.available,
      ),
    ],
  ),
];
