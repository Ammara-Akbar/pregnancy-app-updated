/// Curated bridal wedding venue ideas for Explore → Venues.
class BrideVenue {
  const BrideVenue({
    required this.id,
    required this.name,
    required this.city,
    required this.category,
    required this.capacity,
    required this.priceFromLabel,
    required this.imageAsset,
    required this.tags,
    required this.highlights,
    required this.about,
    this.desiOnly = false,
  });

  final String id;
  final String name;
  final String city;
  final String category;
  final String capacity;
  final String priceFromLabel;
  final String imageAsset;
  final List<String> tags;
  final List<String> highlights;
  final String about;
  final bool desiOnly;
}

abstract final class BrideVenuesData {
  static const categories = <String>[
    'All',
    'Lawn',
    'Banquet',
    'Hotel',
    'Farmhouse',
    'Destination',
  ];

  static const venues = <BrideVenue>[
    BrideVenue(
      id: 'rose_garden_lawn',
      name: 'Rose Garden Lawn',
      city: 'Lahore',
      category: 'Lawn',
      capacity: '400–700 guests',
      priceFromLabel: 'From PKR 450,000',
      imageAsset: 'assets/images/bride_venue_lawn.png',
      tags: ['Outdoor', 'Mehndi-friendly', 'Parking'],
      highlights: [
        'Open lawn with floral arch options',
        'Separate bridal lounge available',
        'Good for daytime mehndi & evening reception',
      ],
      about:
          'A soft outdoor lawn setting that works beautifully for mehndi and '
          'baraat under fairy lights. Ask about monsoon backup tents early.',
      desiOnly: true,
    ),
    BrideVenue(
      id: 'pearl_banquet',
      name: 'Pearl Banquet Hall',
      city: 'Karachi',
      category: 'Banquet',
      capacity: '300–550 guests',
      priceFromLabel: 'From PKR 380,000',
      imageAsset: 'assets/images/bride_venue_banquet.png',
      tags: ['AC halls', 'Stage setup', 'In-house catering'],
      highlights: [
        'Climate-controlled main hall',
        'Stage + LED backdrop packages',
        'Valet and guest flow support',
      ],
      about:
          'A classic banquet option for large guest lists. Confirm décor '
          'restrictions and overtime charges before locking the date.',
      desiOnly: true,
    ),
    BrideVenue(
      id: 'serene_grand_hotel',
      name: 'Serene Grand Hotel',
      city: 'Islamabad',
      category: 'Hotel',
      capacity: '200–450 guests',
      priceFromLabel: 'From PKR 520,000',
      imageAsset: 'assets/images/bride_venue_hotel.png',
      tags: ['Rooms', 'Valet', 'All-in packages'],
      highlights: [
        'Guest rooms for out-of-town family',
        'Bridal suite add-on available',
        'Coordinated catering & décor vendors',
      ],
      about:
          'Ideal if many relatives are traveling. Hotel venues simplify '
          'logistics — compare room blocks and weekend surcharges.',
      desiOnly: true,
    ),
    BrideVenue(
      id: 'olive_farmhouse',
      name: 'Olive Grove Farmhouse',
      city: 'Rawalpindi',
      category: 'Farmhouse',
      capacity: '150–350 guests',
      priceFromLabel: 'From PKR 280,000',
      imageAsset: 'assets/images/bride_venue_farmhouse.png',
      tags: ['Intimate', 'Garden', 'Flexible décor'],
      highlights: [
        'Intimate garden tables & string lights',
        'Flexible décor rules',
        'Great for smaller guest lists',
      ],
      about:
          'A cozy farmhouse feel for couples who want warmth over grandeur. '
          'Check generator backup and restroom capacity for peak hours.',
      desiOnly: true,
    ),
    BrideVenue(
      id: 'coastal_horizon',
      name: 'Coastal Horizon Resort',
      city: 'Gwadar / Beachside',
      category: 'Destination',
      capacity: '80–200 guests',
      priceFromLabel: 'From PKR 650,000',
      imageAsset: 'assets/images/bride_venue_destination.png',
      tags: ['Destination', 'Sunset', 'Stay package'],
      highlights: [
        'Sunset ceremony backdrop',
        'Stay packages for close family',
        'Photogenic coastal setting',
      ],
      about:
          'A destination-style celebration for smaller guest lists. Plan '
          'travel, weather windows, and guest comfort early.',
      desiOnly: true,
    ),
    BrideVenue(
      id: 'willow_estate_lawn',
      name: 'Willow Estate Gardens',
      city: 'Austin',
      category: 'Lawn',
      capacity: '150–300 guests',
      priceFromLabel: 'From \$8,500',
      imageAsset: 'assets/images/bride_venue_lawn.png',
      tags: ['Garden', 'Outdoor', 'Photo spots'],
      highlights: [
        'Manicured gardens for ceremonies',
        'Cocktail lawn + reception patio',
        'Preferred vendor list available',
      ],
      about:
          'An elegant garden estate for outdoor ceremonies with soft evening '
          'lighting. Confirm tent requirements for weather contingency.',
    ),
    BrideVenue(
      id: 'atelier_ballroom',
      name: 'Atelier Ballroom',
      city: 'Chicago',
      category: 'Banquet',
      capacity: '180–400 guests',
      priceFromLabel: 'From \$12,000',
      imageAsset: 'assets/images/bride_venue_banquet.png',
      tags: ['Ballroom', 'Downtown', 'In-house AV'],
      highlights: [
        'High-ceiling ballroom with soft lighting',
        'Built-in AV and stage options',
        'Easy hotel partner nearby',
      ],
      about:
          'A polished indoor ballroom for formal receptions. Ask about '
          'corkage, overtime, and dual-ceremony setups if needed.',
    ),
    BrideVenue(
      id: 'harbour_view_hotel',
      name: 'Harbour View Hotel',
      city: 'Toronto',
      category: 'Hotel',
      capacity: '120–280 guests',
      priceFromLabel: 'From \$10,500',
      imageAsset: 'assets/images/bride_venue_hotel.png',
      tags: ['Skyline', 'Guest rooms', 'Packages'],
      highlights: [
        'City skyline reception spaces',
        'Room blocks for guests',
        'On-site coordinator support',
      ],
      about:
          'Hotel venues keep lodging and celebration in one place — useful '
          'when guests fly in. Compare Saturday vs weekday rates.',
    ),
    BrideVenue(
      id: 'maple_barn',
      name: 'Maple Creek Barn',
      city: 'Vermont',
      category: 'Farmhouse',
      capacity: '90–220 guests',
      priceFromLabel: 'From \$7,200',
      imageAsset: 'assets/images/bride_venue_farmhouse.png',
      tags: ['Rustic', 'Barn', 'Weekend rental'],
      highlights: [
        'Rustic barn + outdoor ceremony meadow',
        'Weekend rental packages',
        'Flexible décor and styling',
      ],
      about:
          'A warm rustic option for intimate celebrations. Confirm heating, '
          'restrooms, and catering kitchen access.',
    ),
    BrideVenue(
      id: 'azure_shore',
      name: 'Azure Shore Retreat',
      city: 'Bali',
      category: 'Destination',
      capacity: '40–120 guests',
      priceFromLabel: 'From \$9,800',
      imageAsset: 'assets/images/bride_venue_destination.png',
      tags: ['Beach', 'Micro-wedding', 'Resort'],
      highlights: [
        'Beachfront ceremony setups',
        'Resort rooms for close guests',
        'Micro-wedding friendly capacity',
      ],
      about:
          'Destination micro-weddings need early guest travel planning. '
          'Confirm monsoon seasons and legal ceremony requirements.',
    ),
  ];

  static List<BrideVenue> forRegion({required bool isDesi}) {
    return [
      for (final venue in venues)
        if (isDesi ? venue.desiOnly : !venue.desiOnly) venue,
    ];
  }
}
