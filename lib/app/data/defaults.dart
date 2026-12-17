import 'package:flutter/material.dart';

import '../models/entities.dart';

/// Icon keys are stored instead of code points so release builds can keep
/// icon tree-shaking enabled.
const Map<String, IconData> kCategoryIcons = {
  'food': Icons.restaurant,
  'transport': Icons.directions_bus,
  'groceries': Icons.local_grocery_store,
  'bills': Icons.receipt_long,
  'shopping': Icons.shopping_bag,
  'health': Icons.local_hospital,
  'salary': Icons.payments,
  'transfer': Icons.swap_horiz,
  'entertainment': Icons.movie,
  'other': Icons.category,
  'home': Icons.home,
  'education': Icons.school,
  'coffee': Icons.local_cafe,
  'phone': Icons.phone_android,
  'fuel': Icons.local_gas_station,
  'gift': Icons.card_giftcard,
  'family': Icons.family_restroom,
  'savings': Icons.savings,
  'church': Icons.volunteer_activism,
  'travel': Icons.flight,
};

const List<int> kCategoryColors = [
  0xFFE57373, 0xFFF06292, 0xFFBA68C8, 0xFF9575CD, 0xFF7986CB, 0xFF64B5F6,
  0xFF4FC3F7, 0xFF4DD0E1, 0xFF4DB6AC, 0xFF81C784, 0xFFAED581, 0xFFFFD54F,
  0xFFFFB74D, 0xFFFF8A65, 0xFFA1887F, 0xFF90A4AE,
];

IconData categoryIcon(String key) => kCategoryIcons[key] ?? Icons.category;

const String kTransferCategoryId = 'transfers';

const List<LedgerCategory> kDefaultCategories = [
  LedgerCategory(id: 'food', name: 'Food & Dining', nameAm: 'ምግብ እና መመገቢያ', icon: 'food', color: 0xFFFF8A65, order: 0, kind: CategoryKind.expense, keywords: ['restaurant', 'cafe', 'coffee', 'pizza', 'burger', 'ምግብ']),
  LedgerCategory(id: 'transport', name: 'Transport', nameAm: 'ትራንስፖርት', icon: 'transport', color: 0xFF64B5F6, order: 1, kind: CategoryKind.expense, keywords: ['ride', 'taxi', 'feres', 'fuel', 'transport', 'total energies', 'ትራንስፖርት']),
  LedgerCategory(id: 'groceries', name: 'Groceries', nameAm: 'ሸቀጣሸቀጥ', icon: 'groceries', color: 0xFF81C784, order: 2, kind: CategoryKind.expense, keywords: ['supermarket', 'market', 'grocery', 'shoa']),
  LedgerCategory(id: 'bills', name: 'Bills & Utilities', nameAm: 'ክፍያዎች እና አገልግሎቶች', icon: 'bills', color: 0xFFFFD54F, order: 3, kind: CategoryKind.expense, keywords: ['electric', 'water', 'airtime', 'package', 'pay bill', 'ethio telecom', 'safaricom', 'internet', 'eeu']),
  LedgerCategory(id: 'shopping', name: 'Shopping', nameAm: 'ግብይት', icon: 'shopping', color: 0xFFBA68C8, order: 4, kind: CategoryKind.expense, keywords: ['shop', 'store', 'mall']),
  LedgerCategory(id: 'health', name: 'Health', nameAm: 'ጤና', icon: 'health', color: 0xFFE57373, order: 5, kind: CategoryKind.expense, keywords: ['pharmacy', 'hospital', 'clinic', 'ፋርማሲ']),
  LedgerCategory(id: 'salary', name: 'Salary / Income', nameAm: 'ደመወዝ / ገቢ', icon: 'salary', color: 0xFF4DB6AC, order: 6, kind: CategoryKind.income, keywords: ['salary', 'payroll', 'ደመወዝ']),
  LedgerCategory(id: kTransferCategoryId, name: 'Transfers', nameAm: 'ዝውውሮች', icon: 'transfer', color: 0xFF90A4AE, order: 7, system: true),
  LedgerCategory(id: 'entertainment', name: 'Entertainment', nameAm: 'መዝናኛ', icon: 'entertainment', color: 0xFF9575CD, order: 8, kind: CategoryKind.expense, keywords: ['cinema', 'dstv', 'netflix', 'canal']),
  LedgerCategory(id: 'other', name: 'Other', nameAm: 'ሌላ', icon: 'other', color: 0xFFA1887F, order: 9),
];

/// Seeded on first launch; users can edit/disable/remove them.
const List<WhitelistedSender> kDefaultSenders = [
  WhitelistedSender(id: 'seed_cbe', address: 'CBE', label: 'Commercial Bank of Ethiopia'),
  WhitelistedSender(id: 'seed_telebirr', address: 'telebirr', label: 'telebirr'),
  WhitelistedSender(id: 'seed_127', address: '127', label: 'telebirr (127)'),
  WhitelistedSender(id: 'seed_boa', address: 'BoA', label: 'Bank of Abyssinia'),
  WhitelistedSender(id: 'seed_mpesa', address: 'M-PESA', label: 'M-PESA'),
];

const List<String> kCurrencies = ['ETB', 'USD', 'EUR', 'KES', 'GBP', 'AED'];
