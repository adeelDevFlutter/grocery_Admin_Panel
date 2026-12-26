class AppConstants {
  // ── APPWRITE ──────────────────────────────────────────
  static const String endpoint  = 'https://fra.cloud.appwrite.io/v1';
  static const String projectId = '6a14bcf800093850cd34';
  static const String databaseId = '6a14c8ec001f0b6a8a86';
  static const String productsCollection = 'products';
  static const String ordersCollection   = 'orders';
  static const String reviewsCollection  = '6b1b1532001b80545b89'; // Aadi console se banayi — auto-generated Collection ID (`reviews` nahi)
  static const String bannersCollection  = 'banners'; // Publicity banner (Dec 2026) — app ke home par search ke neeche
  static const String bucketId = 'product_images';

  // ORDER NOTIFICATIONS Function (app repo:
  // functions/send-order-notification). Console mein banane
  // ke baad ID yahan dalni hai — khaali ho to panel call
  // skip kar deta hai. FCM chabi ab sirf Function ke secret
  // mein hai, panel code mein NAHI.

  static const String orderNotificationFunctionId = '6b3026ce0021770d8277';

  // ── ADMIN ─────────────────────────────────────────────
  // Admin ka password code mein NAHI hai (public repo +
  // public hosting link — code mein password hota to koi
  // bhi parh kar panel mein ghus sakta tha). Login par
  // Appwrite server khud email/password verify karta hai.
  // Ye sirf admin user ki ID hai (secret nahi) — session
  // banne ke baad check hota hai ke login isi admin ka
  // hai, kisi customer ka nahi. Admin user badle to ye
  // ID Appwrite console (Auth → Users) se update karein.
  static const String adminUserId = '6b149cc99e426f9bc973';

  // ── CATEGORIES ────────────────────────────────────────
  static const categories = {
  '6a14cde30026a8596957': {
    'name': 'Fresh',
    'emoji': '🛒',
  },

  '6a14cdf30033f645f660': {
    'name': 'Fruits',
    'emoji': '🍎',
  },

  '6a14ce250012e51ea01a': {
    'name': 'Vegetables',
    'emoji': '🥦',
  },

  '6a14ce35002852b7206a': {
    'name': 'Drinks',
    'emoji': '🥤',
  },

  '6a14ce4700166882c3ae': {
    'name': 'Bakery',
    'emoji': '🍞',
  },

  '6a14ce57001012b1d90c': {
    'name': 'Dairy',
    'emoji': '🥛',
  },

  '6a14ce6a00101d12a16a': {
    'name': 'Snacks',
    'emoji': '🍪',
  },

  '6a14ce76000e5c46eae4': {
    'name': 'Meat',
    'emoji': '🍖',
  },

  '6a24b65000356aa86ebf': {
    'name': 'Babies Item',
    'emoji': '👶',
  },

  '6a6bb58d003d3ffd0df7': {
  'name': 'Edible Grocery',
  'emoji': '🛍️',
},

'6a6bb9a60035a9de6e46': {
  'name': 'Home Care',
  'emoji': '🧴',
},

'6a6bb9bb00044071913f': {
  'name': 'Frozen',
  'emoji': '🧊',
},

'6a80a0e4002f694d0bc2': {
      'name': 'Pet Essentials',
      'emoji': '🐾',
    },

    '6a80a0c000230baa25dc': {
      'name': 'Cosmetics',
      'emoji': '💄',
    },

'6a8da13c001b5ac6bb83': {
      'name': 'Cylinders Refill',
      'emoji': '🐾',
    },

    '6a8da1530029f123725c': {
      'name': 'photocopy',
      'emoji': '💄',
    },
    '6adcb29f0008a56a6eed': {
      'name': 'Feminine Care',
      'emoji': '🧖‍♀️',
    },
};

  // ── IMAGE URL ─────────────────────────────────────────
  static String imageUrl(String fileId) =>
      '$endpoint/storage/buckets/$bucketId/files/$fileId/view?project=$projectId';
}
