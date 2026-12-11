import '../models/review.dart';

/// Sample reviews from other shoppers, so a fresh install does not show an
/// empty review section.
///
/// These are never persisted and never credited to the signed-in account:
/// [Review.userKey] stays empty, which keeps them out of Profile → Reviews
/// while still letting them appear on the product they belong to.
const List<Review> seedReviews = <Review>[
  Review(
    id: 's1',
    author: 'Alina K.',
    rating: 5,
    date: '28 November 2026, 18:42',
    text:
        'Bought it for online lessons and it works perfectly with my laptop. '
        'The tablet is light, the surface is smooth and the pen does not '
        'need a battery. Delivery took four days.',
    productId: '1',
    productTitle: 'XP PEN DECO 1337 LAVA',
    productImage: 'p_tablet',
    avatar: 'avatar_maria',
    photos: <String>['p_tablet', 'p_box'],
  ),
  Review(
    id: 's2',
    author: 'Danil M.',
    rating: 4,
    date: '12 November 2026, 09:15',
    text:
        'Great tablet for the price. The shortcut keys are handy once you '
        'get used to them. I only wish the cable in the box was a bit '
        'longer.',
    productId: '1',
    productTitle: 'XP PEN DECO 1337 LAVA',
    productImage: 'p_tablet',
    avatar: 'avatar_2',
    photos: <String>['p_color'],
  ),
  Review(
    id: 's3',
    author: 'Maria dana',
    rating: 5,
    date: '3 November 2026, 19:37',
    text:
        'Gorgeous design and works perfectly. The manual is included and the '
        'packaging arrived in great shape, which only raises trust in the '
        'seller.',
    productId: '1',
    productTitle: 'XP PEN DECO 1337 LAVA',
    productImage: 'p_tablet',
    avatar: 'avatar_maria',
    photos: <String>['p_tablet', 'p_box', 'p_warranty'],
  ),
  Review(
    id: 's4',
    author: 'Timur A.',
    rating: 5,
    date: '21 November 2026, 13:05',
    text:
        'Using it for illustration work every day. Pressure sensitivity is '
        'smooth and the drivers installed without any issues on Windows.',
    productId: '2',
    productTitle: 'XPpen Deco 01 V3',
    productImage: 'p_tablet',
    avatar: 'avatar_2',
  ),
  Review(
    id: 's5',
    author: 'Aizada S.',
    rating: 4,
    date: '9 November 2026, 20:11',
    text:
        'Nice starter tablet. The pen feels a little light compared to my '
        'old one, but it draws accurately and the price is fair.',
    productId: '2',
    productTitle: 'XPpen Deco 01 V3',
    productImage: 'p_tablet',
    avatar: 'avatar_maria',
  ),
  Review(
    id: 's6',
    author: 'Meerim T.',
    rating: 5,
    date: '17 November 2026, 11:48',
    text:
        'The size is just right for my desk and it fits in a backpack. '
        'Colours on the box photo match the real device.',
    productId: '3',
    productTitle: 'XP-Pen Deco 640',
    productImage: 'p_box',
    avatar: 'avatar_maria',
  ),
  Review(
    id: 's7',
    author: 'Nikolay P.',
    rating: 4,
    date: '30 October 2026, 16:22',
    text:
        'Works well with Photoshop and Krita. Took me a while to set up the '
        'shortcut buttons, but after that it is very convenient.',
    productId: '3',
    productTitle: 'XP-Pen Deco 640',
    productImage: 'p_box',
    avatar: 'avatar_default',
  ),
  Review(
    id: 's8',
    author: 'Saltanat J.',
    rating: 5,
    date: '24 November 2026, 10:34',
    text:
        'The pen is light and precise, no noticeable lag. Extra nibs in the '
        'box are a nice touch.',
    productId: '4',
    productTitle: 'XP-Pen Stylus PN01',
    productImage: 'p_pen',
    avatar: 'avatar_2',
    photos: <String>['p_pen'],
  ),
  Review(
    id: 's9',
    author: 'Ilya V.',
    rating: 4,
    date: '2 November 2026, 21:07',
    text:
        'Bought it as a spare pen for my Deco tablet. Works exactly like the '
        'original one, only the side buttons feel slightly softer.',
    productId: '4',
    productTitle: 'XP-Pen Stylus PN01',
    productImage: 'p_pen',
    avatar: 'avatar_default',
  ),
  Review(
    id: 's10',
    author: 'Adilet N.',
    rating: 5,
    date: '19 November 2026, 14:50',
    text:
        'Replaced the nib after a year of drawing and the pen feels brand '
        'new again. Ten pieces will last a long time.',
    productId: '5',
    productTitle: 'XP-Pen nib set',
    productImage: 'p_nibs',
    avatar: 'avatar_maria',
    photos: <String>['p_nibs'],
  ),
  Review(
    id: 's11',
    author: 'Elena R.',
    rating: 4,
    date: '6 November 2026, 08:26',
    text:
        'Original nibs, fit my stylus perfectly. Removing the old nib took a '
        'little effort, but that is expected.',
    productId: '5',
    productTitle: 'XP-Pen nib set',
    productImage: 'p_nibs',
    avatar: 'avatar_2',
  ),
  Review(
    id: 's12',
    author: 'Cholpon B.',
    rating: 5,
    date: '23 November 2026, 12:03',
    text:
        'Holds my pen and two spare nibs, and the desk stays tidy. The '
        'material does not slide around.',
    productId: '6',
    productTitle: 'Pen holder',
    productImage: 'cat_holder',
    avatar: 'avatar_default',
  ),
  Review(
    id: 's13',
    author: 'Rustam K.',
    rating: 4,
    date: '1 November 2026, 17:41',
    text:
        'Simple and useful. I would prefer a slightly wider base, but for '
        'this price it does the job.',
    productId: '6',
    productTitle: 'Pen holder',
    productImage: 'cat_holder',
    avatar: 'avatar_2',
  ),
  Review(
    id: 's14',
    author: 'Dana S.',
    rating: 5,
    date: '26 November 2026, 09:58',
    text:
        'The cable is sturdy and the connector fits tightly. No connection '
        'drops during long drawing sessions.',
    productId: '7',
    productTitle: 'XP-Pen ACK05 USB-C cable',
    productImage: 'p_cable',
    avatar: 'avatar_maria',
    photos: <String>['p_cable'],
  ),
  Review(
    id: 's15',
    author: 'Farid H.',
    rating: 3,
    date: '14 October 2026, 19:12',
    text:
        'Good quality cable, but one metre turned out to be too short for my '
        'setup. Check the length before ordering.',
    productId: '7',
    productTitle: 'XP-Pen ACK05 USB-C cable',
    productImage: 'p_cable',
    avatar: 'avatar_default',
  ),
  Review(
    id: 's16',
    author: 'Medina A.',
    rating: 4,
    date: '20 November 2026, 15:37',
    text:
        'Comfortable grip and accurate tracking. It took a couple of days to '
        'get used to the tapered end.',
    productId: '8',
    productTitle: 'XP-Pen P05R stylus',
    productImage: 'cat_stylus',
    avatar: 'avatar_maria',
  ),
  Review(
    id: 's17',
    author: 'Sergei L.',
    rating: 5,
    date: '8 November 2026, 18:20',
    text:
        'Feels more solid than the pen that came with my tablet and the '
        'buttons are easy to reach. Recommended as an upgrade.',
    productId: '8',
    productTitle: 'XP-Pen P05R stylus',
    productImage: 'cat_stylus',
    avatar: 'avatar_2',
  ),
  Review(
    id: 's18',
    author: 'Gulnara O.',
    rating: 5,
    date: '25 November 2026, 11:14',
    text:
        'The larger work area makes a real difference for detailed work. '
        'Build quality is excellent and the dial is very handy.',
    productId: '9',
    productTitle: 'XP-Pen Deco Pro MW',
    productImage: 'hero_deco',
    avatar: 'avatar_maria',
    photos: <String>['p_tablet'],
  ),
  Review(
    id: 's19',
    author: 'Arman Z.',
    rating: 5,
    date: '18 November 2026, 20:45',
    text:
        'Expensive, but worth it if you draw every day. Pairs quickly and '
        'the wireless mode works without noticeable delay.',
    productId: '9',
    productTitle: 'XP-Pen Deco Pro MW',
    productImage: 'hero_deco',
    avatar: 'avatar_2',
  ),
  Review(
    id: 's20',
    author: 'Viktoria D.',
    rating: 4,
    date: '5 November 2026, 13:29',
    text:
        'Great tablet overall. The only downside is that it takes a lot of '
        'desk space, so check your setup first.',
    productId: '9',
    productTitle: 'XP-Pen Deco Pro MW',
    productImage: 'hero_deco',
    avatar: 'avatar_default',
  ),
  Review(
    id: 's21',
    author: 'Nurlan E.',
    rating: 4,
    date: '22 November 2026, 10:06',
    text:
        'Applies without bubbles if you clean the screen first. The matte '
        'finish reduces glare nicely.',
    productId: '10',
    productTitle: 'Deco screen protector',
    productImage: 'p_guide',
    avatar: 'avatar_default',
    photos: <String>['p_guide'],
  ),
  Review(
    id: 's22',
    author: 'Asel M.',
    rating: 5,
    date: '10 November 2026, 16:53',
    text:
        'Fits my tablet exactly and does not affect pen sensitivity. Happy '
        'with the purchase.',
    productId: '10',
    productTitle: 'Deco screen protector',
    productImage: 'p_guide',
    avatar: 'avatar_maria',
  ),
];
