import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'cinema_venue.dart';
import 'concession_product.dart';

const List<CinemaVenue> cinemaVenues = [
  CinemaVenue(
    id: 'centro',
    name: 'CIN SEVEN · CENTRO',
    address: 'Av. Independencia 120 · Centro',
    rooms: [
      CinemaRoom(
        id: 'prime',
        name: 'CIN 7 PRIME',
        format: '4K LASER · DOLBY ATMOS',
        price: 125,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 10,
        premiumRows: ['F', 'G'],
        times: ['12:30', '15:20', '18:10', '21:00'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'imax',
        name: 'CIN 7 IMAX',
        format: 'IMAX LASER · PANTALLA GIGANTE',
        price: 155,
        premiumSurcharge: 30,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'],
        seatsPerRow: 12,
        premiumRows: ['G', 'H'],
        times: ['11:50', '14:50', '17:50', '20:50'],
        theme: 'imax',
      ),
      CinemaRoom(
        id: 'luxe',
        name: 'CIN 7 LUXE',
        format: 'BUTACA RECLINABLE · ATMOS',
        price: 185,
        premiumSurcharge: 0,
        rows: ['A', 'B', 'C', 'D', 'E'],
        seatsPerRow: 8,
        premiumRows: [],
        times: ['13:10', '16:10', '19:10', '22:10'],
        theme: 'luxe',
      ),
    ],
  ),
  CinemaVenue(
    id: 'norte',
    name: 'CIN SEVEN · NORTE',
    address: 'Paseo del Norte 880 · Zona Norte',
    rooms: [
      CinemaRoom(
        id: 'premiere',
        name: 'CIN 7 PREMIÈRE',
        format: '4K · SONIDO ENVOLVENTE',
        price: 115,
        premiumSurcharge: 20,
        rows: ['A', 'B', 'C', 'D', 'E', 'F'],
        seatsPerRow: 10,
        premiumRows: ['E', 'F'],
        times: ['12:15', '15:15', '18:15', '21:15'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'ultra',
        name: 'CIN 7 ULTRA',
        format: 'PANTALLA XL · 4K LASER',
        price: 145,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 12,
        premiumRows: ['F', 'G'],
        times: ['12:45', '15:45', '18:45', '21:45'],
        theme: 'imax',
      ),
    ],
  ),
  CinemaVenue(
    id: 'sur',
    name: 'CIN SEVEN · SUR',
    address: 'Boulevard del Sur 540 · Distrito Sur',
    rooms: [
      CinemaRoom(
        id: 'studio',
        name: 'CIN 7 STUDIO',
        format: '4K · SONIDO CIN SEVEN',
        price: 99,
        premiumSurcharge: 15,
        rows: ['A', 'B', 'C', 'D', 'E', 'F'],
        seatsPerRow: 8,
        premiumRows: ['E', 'F'],
        times: ['13:00', '16:00', '19:00', '22:00'],
        theme: 'prime',
      ),
      CinemaRoom(
        id: 'black',
        name: 'CIN 7 BLACK',
        format: 'PANTALLA PANORÁMICA · ATMOS',
        price: 135,
        premiumSurcharge: 25,
        rows: ['A', 'B', 'C', 'D', 'E', 'F', 'G'],
        seatsPerRow: 10,
        premiumRows: ['F', 'G'],
        times: ['12:00', '15:00', '18:00', '21:00'],
        theme: 'luxe',
      ),
    ],
  ),
];

const List<String> concessionCategories = [
  'Todo',
  'Combos',
  'Palomitas',
  'Bebidas',
  'Snacks',
  'Coleccionables',
];

const List<ConcessionProduct> concessionProducts = [
  ConcessionProduct(
    id: 'classic-popcorn',
    name: 'Palomitas clásicas',
    description: 'Recién hechas · tamaño grande',
    price: 89,
    imageAsset: 'assets/concessions/palomitas-clasicas.jpg',
    category: 'Palomitas',
    tag: 'FAVORITAS',
    accent: Color(0xFFC72E45),
  ),
  ConcessionProduct(
    id: 'caramel-popcorn',
    name: 'Palomitas caramelo',
    description: 'Crujientes con caramelo dulce',
    price: 109,
    imageAsset: 'assets/concessions/palomitas-caramelo.jpg',
    category: 'Palomitas',
    tag: 'DULCES',
    accent: Color(0xFFD68A36),
  ),
  ConcessionProduct(
    id: 'butter-popcorn',
    name: 'Palomitas mantequilla',
    description: 'Extra mantequilla · tamaño jumbo',
    price: 99,
    imageAsset: 'assets/concessions/popcorn.jpg',
    category: 'Palomitas',
    tag: 'JUMBO',
    accent: Color(0xFFBD7C29),
  ),
  ConcessionProduct(
    id: 'soda',
    name: 'Refresco',
    description: '600 ml · elige tu sabor favorito',
    price: 59,
    imageAsset: 'assets/concessions/refresco-helado.jpg',
    category: 'Bebidas',
    tag: 'BEBIDAS',
    accent: Color(0xFF6C50CF),
  ),
  ConcessionProduct(
    id: 'water',
    name: 'Agua natural',
    description: 'Agua embotellada · 600 ml',
    price: 39,
    imageAsset: 'assets/concessions/agua-purificada.jpg',
    category: 'Bebidas',
    tag: 'FRESCA',
    accent: Color(0xFF348AA8),
  ),
  ConcessionProduct(
    id: 'nachos',
    name: 'Nachos con queso',
    description: 'Totopos crujientes · queso caliente',
    price: 99,
    imageAsset: 'assets/concessions/nachos.jpg',
    category: 'Snacks',
    tag: 'ANTOJOS',
    accent: Color(0xFFD06D28),
  ),
  ConcessionProduct(
    id: 'hotdog',
    name: 'Hot dog clásico',
    description: 'Pan suave · salchicha · aderezos',
    price: 89,
    imageAsset: 'assets/concessions/hot-dog-clasico.jpg',
    category: 'Snacks',
    tag: 'RECIÉN HECHO',
    accent: Color(0xFFB84733),
  ),
  ConcessionProduct(
    id: 'chocolate',
    name: 'Chocolate de cine',
    description: 'Barra de chocolate con leche',
    price: 49,
    imageAsset: 'assets/concessions/chocolates.jpg',
    category: 'Snacks',
    tag: 'DULCE',
    accent: Color(0xFF80503C),
  ),
  ConcessionProduct(
    id: 'combo-pareja',
    name: 'Combo pareja',
    description: 'Palomitas grandes · 2 refrescos · chocolate',
    price: 199,
    imageAsset: 'assets/concessions/combo-pareja.jpg',
    category: 'Combos',
    combo: true,
    tag: 'FAVORITO',
    accent: Color(0xFFBB2D57),
  ),
  ConcessionProduct(
    id: 'combo-amigos',
    name: 'Combo entre amigos',
    description: 'Palomitas · nachos · 3 bebidas',
    price: 279,
    imageAsset: 'assets/concessions/combo-amigos.jpg',
    category: 'Combos',
    combo: true,
    tag: 'PARA COMPARTIR',
    accent: Color(0xFF5947BB),
  ),
  ConcessionProduct(
    id: 'combo-familiar',
    name: 'Combo familiar',
    description: 'Palomitas jumbo · nachos · 4 bebidas',
    price: 329,
    imageAsset: 'assets/concessions/combo-familiar.jpg',
    category: 'Combos',
    combo: true,
    tag: 'GRAN FORMATO',
    accent: Color(0xFF346F59),
  ),
  ConcessionProduct(
    id: 'combo-maraton',
    name: 'Combo maratón',
    description: '2 palomitas · 2 nachos · 4 bebidas',
    price: 359,
    imageAssets: [
      'assets/concessions/popcorn.jpg',
      'assets/concessions/soda-cup.jpg',
      'assets/concessions/nachos.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PARA LA FUNCIÓN',
    accent: Color(0xFF324B91),
  ),
  ConcessionProduct(
    id: 'club-duo',
    name: 'Combo Dúo Club',
    description: 'Palomitas grandes · 2 refrescos · precio exclusivo de socio',
    price: 169,
    imageAssets: [
      'assets/concessions/palomitas-clasicas.jpg',
      'assets/concessions/refresco-helado.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PRECIO CLUB',
    accent: Color(0xFFA72B50),
  ),
  ConcessionProduct(
    id: 'club-maraton',
    name: 'Combo Maratón Club',
    description: '2 palomitas · nachos · 4 bebidas · precio exclusivo de socio',
    price: 319,
    imageAssets: [
      'assets/concessions/popcorn.jpg',
      'assets/concessions/soda-cup.jpg',
      'assets/concessions/nachos.jpg',
    ],
    category: 'Combos',
    combo: true,
    tag: 'PRECIO CLUB',
    accent: Color(0xFF5A48A8),
  ),
  ConcessionProduct(
    id: 'collectible-bucket',
    name: 'Palomera colección Dune',
    description: 'Edición especial · dos modelos',
    price: 249,
    imageAsset: 'assets/concessions/palomera-dune.jpg',
    category: 'Coleccionables',
    tag: 'COLECCIONABLE',
    accent: Color(0xFF3D5968),
  ),
  ConcessionProduct(
    id: 'collectible-cup',
    name: 'Vaso CIN SEVEN',
    description: 'Vaso reutilizable · edición de colección',
    price: 169,
    imageAsset: 'assets/concessions/soda-cup.jpg',
    category: 'Coleccionables',
    tag: 'EDICIÓN CIN SEVEN',
    accent: Color(0xFFBB2841),
  ),
];

String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String addCalendarDays(String dateString, int days) {
  final parsed = DateTime.tryParse('${dateString}T12:00:00') ?? DateTime.now();
  return dateKey(parsed.add(Duration(days: days)));
}

String formatScreeningDate(String dateString) {
  final parsed = DateTime.tryParse('${dateString}T12:00:00');
  if (parsed == null) return dateString;
  try {
    return DateFormat('EEE d MMM', 'es_MX').format(parsed);
  } catch (_) {
    return DateFormat('EEE d MMM').format(parsed);
  }
}
