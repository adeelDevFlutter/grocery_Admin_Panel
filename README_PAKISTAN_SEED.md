# Pakistan region product seed — admin panel

Pakistan launch seed for the grocery admin panel. **Nothing in this PR
writes to Appwrite and nothing is pushed to `main` directly** — this is a
review branch. Merge it, then import the products into Appwrite (see below).

## What is in this PR

| File | What it is |
|---|---|
| `lib/data/seed/pakistan_products_seed.json` | 60 products, 12 categories × 5, region `PK` / `Pakistan`, prices in PKR |
| `lib/data/seed/pakistan_products_seed.dart` | Same 60 products as a Dart `const List<Map<String, dynamic>>`, matching `ProductModel.toMap()` plus `region` / `regionName` |
| `lib/data/models/product_model.dart` | `region` / `regionName` added (default `'PK'` / `'Pakistan'`), in the constructor, `fromMap` and `toMap` |
| `README_PAKISTAN_SEED.md` | This file — import guide and image note |

## Categories covered (5 products each = 60)

Fruits, Vegetables, Dairy, Bakery, Edible Grocery, Drinks, Snacks, Meat,
Fresh, Home Care, Frozen, Babies Item.

Skipped on purpose: Pet Essentials, Cosmetics, Cylinders Refill, photocopy
and Feminine Care — the brief was the 12 main grocery categories. They can
be added later in the same format using their Appwrite category IDs in
`app_constants.dart`. No fake Appwrite IDs were invented: every `category`
value is one of the real IDs from the admin panel, and `imageId` is left
empty in the seed until an image is actually uploaded (Appwrite returns
the real file ID then).

Prices are realistic Pakistan PKR prices (e.g. Basmati Rice 1 kg Rs 520,
Chakki Atta 10 kg Rs 1,450, Olper's Milk 1 litre Rs 380). Treat them as a
starting point and adjust before launch. 7 products are marked featured:
Sindhri Mango, Olper's Full Cream Milk, Dawn Brown Bread, Basmati Rice,
Chakki Atta, Chicken (Whole), Nestlé Cerelac Wheat.

Every product has: `name`, `name_ur`, `description`, `description_ur`,
`brand`, `brand_ur`, `price` (PKR, > 0), `unit`, `stock`, `isAvailable`,
`isFeatured`, `category`, `region` = `PK`, `regionName` = `Pakistan`.

## Images — real generic photos, under 10 KB, NOT in this PR

The 60 product images are **real generic photos of the food/product type**
(e.g. a pile of mangoes, a bowl of rice, a milk carton), sourced via image
search, resized to 280×210 and compressed to WebP. Every file is under
10,240 bytes: range 870–10,052 bytes, 60/60 pass, 0 placeholders kept.

They are **not in this PR** because the GitHub snapshot push used here
accepts UTF-8 text files only — it rejects binary files, and
`create_or_update_file` also takes text content only (it base64-encodes
the text itself; there is no binary/base64 input). So the WebP files were
deliberately left out of the commit.

The images live in the workspace seed folder:
`~/workspace/grocery-pakistan-seed/images/` (60 files), with provenance in
`~/workspace/grocery-pakistan-seed/images_manifest.csv`
(`filename, bytes, width, height, source_url, page_url, status, slug`).

**Licence note:** these are generic photos of the product type, not brand
pack shots. Their licences were not individually verified, so treat them
as seed/demo images — replace them with your own product photos before a
public launch if you want fully licensed originals.

### Appwrite upload plan for the images

Upload each image **before** creating its product, using the admin panel's
own service, so the field mapping stays identical to the form:

```dart
final imageId = await AppwriteService.uploadImage(
  await File('images/${map['image']}').readAsBytes(),
  map['image'] as String, // e.g. 'basmati-rice-1kg.webp'
);
final product = ProductModel.fromMap({...map, 'imageId': imageId}, '');
await AppwriteService.createProduct(product);
```

`AppwriteService.uploadImage` uploads to the `product_images` bucket and
returns the real file ID — do **not** type the filename into `imageId`
yourself. The full scripted import is in the workspace seed README
(`~/workspace/grocery-pakistan-seed/README.md`, Option B).

## Before importing: Appwrite first

1. Appwrite console → Databases → `products` collection → add attribute
   `region`, type String, size ~10, default `'PK'`.
2. Same for `regionName`, type String, size ~50 (optional, only if used).
3. Only then run the seed import — otherwise `createProduct` will reject
   the unknown attributes.

## Import — Option A (manual, recommended for a first run)

1. Open the admin panel → Products → **Add Product**.
2. For each product in `lib/data/seed/pakistan_products_seed.json`, copy:
   name, Urdu name, English description, Urdu description, brand,
   Urdu brand, price, unit, stock, category, Available = yes.
3. Upload the matching image from the workspace `images/` folder.
   `ProductsController.saveProduct` uploads it with
   `AppwriteService.uploadImage` and stores the returned file ID as
   `imageId`.
4. Save. Import a few first, check they show in the customer app, then
   do the rest.

## Import — Option B (script, all 60 at once)

Use the script in the workspace seed README, Option B. It loops over
`pakistanProductsSeed`, uploads each image first, then calls
`AppwriteService.createProduct`. Run a few products at a time first,
verify them in the admin panel and in the app, then run the rest. Check
for an existing product with the same name + category before creating
a duplicate.

## Follow-up needed (not in this PR)

`ProductsController.saveProduct` (`lib/modules/products/products_controller.dart`)
rebuilds the `ProductModel` without `region` / `regionName`, so an edit in
the admin panel would drop the region. Add these two lines there when
you next touch that file:

```dart
region: product.region,
regionName: product.regionName,
```

## Verification done

- `python3 -m json.tool lib/data/seed/pakistan_products_seed.json` — valid JSON.
- Every product checked: `name`, `name_ur`, `description`,
  `description_ur`, `brand`, `brand_ur`, `price > 0`, `unit`, and a
  `category` ID from the admin panel's real category list; `region` = `PK`
  on all 60.
- Every image file exists and is under 10,240 bytes (range 870–10,052
  bytes; see `images_manifest.csv` in the workspace).
- Branch `seed/pakistan-products-pk` was created from `main`
  `6a93651afded2648a2ade96044a9e408cf0a8a86`; this PR merges it into `main`.
