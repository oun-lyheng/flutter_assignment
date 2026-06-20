'use strict';

const db = require('./src/models');

const categoriesData = [
  { name: 'Lifestyle', iconUrl: 'https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270001/category_lifestyle.png' },
  { name: 'Running', iconUrl: 'https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270002/category_running.png' },
  { name: 'Basketball', iconUrl: 'https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270003/category_basketball.png' },
  { name: 'Training', iconUrl: 'https://res.cloudinary.com/dgmoie8ei/image/upload/v1718270004/category_training.png' }
];

const productsData = [
  {
    name: 'Nike Air Force 1 \'07',
    brand: 'Nike',
    price: 115.00,
    rating: 4.8,
    reviews: 1240,
    imageUrl: 'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_air_force_1',
    categoryName: 'Lifestyle',
    colors: '#FFFFFF,#000000,#004c8f',
    sizes: 'US 7,US 8,US 9,US 10,US 11',
    description: 'The radiance lives on in the Nike Air Force 1 \'07, the basketball original that puts a fresh spin on what you know best: durably stitched overlays, clean finishes and the perfect amount of flash to make you shine.',
    gallery: [
      'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1606107557195-0e29a4b5b4aa?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Air Jordan 1 Retro High OG',
    brand: 'Jordan',
    price: 180.00,
    rating: 4.9,
    reviews: 950,
    imageUrl: 'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'air_jordan_1',
    categoryName: 'Lifestyle',
    colors: '#FF0000,#000000,#FFFFFF',
    sizes: 'US 8,US 9,US 10,US 11,US 12',
    description: 'Familiar but always fresh, the iconic Air Jordan 1 is remastered for today\'s sneakerhead culture. This Retro High OG edition features premium leather, comfortable cushioning and classic design details.',
    gallery: [
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1608231387042-66d1773070a5?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Air Max 90',
    brand: 'Nike',
    price: 130.00,
    rating: 4.7,
    reviews: 820,
    imageUrl: 'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_air_max_90',
    categoryName: 'Lifestyle',
    colors: '#CCCCCC,#FF4400,#000000',
    sizes: 'US 7,US 8,US 9,US 10,US 11',
    description: 'Nothing as fly, nothing as comfortable, nothing as proven. The Nike Air Max 90 stays true to its OG running roots with the iconic Waffle sole, stitched overlays and classic TPU accents.',
    gallery: [
      'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1608231387042-66d1773070a5?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Pegasus 40',
    brand: 'Nike',
    price: 140.00,
    rating: 4.6,
    reviews: 640,
    imageUrl: 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_pegasus_40',
    categoryName: 'Running',
    colors: '#00FF00,#0000FF,#FFFFFF',
    sizes: 'US 6,US 7,US 8,US 9,US 10,US 11,US 12',
    description: 'A springy ride for every run, the Peg\'s familiar, just-for-you feel returns to help you accomplish your goals. This version has the same responsiveness and neutral support you love, but with improved comfort in those sensitive areas.',
    gallery: [
      'https://images.unsplash.com/photo-1606107557195-0e29a4b5b4aa?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Dunk Low Retro',
    brand: 'Nike',
    price: 115.00,
    rating: 4.8,
    reviews: 1430,
    imageUrl: 'https://images.unsplash.com/photo-1608231387042-66d1773070a5?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_dunk_low',
    categoryName: 'Lifestyle',
    colors: '#000000,#FFFFFF,#CCCCCC',
    sizes: 'US 7,US 8,US 9,US 10,US 11',
    description: 'Created for the hardwood but taken to the streets, the Nike Dunk Low Retro returns with crisp overlays and original team colors. This basketball icon channels \'80s vibes with premium leather.',
    gallery: [
      'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=600&auto=format&fit=crop&q=80',
      'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Blazer Mid \'77 Vintage',
    brand: 'Nike',
    price: 105.00,
    rating: 4.5,
    reviews: 510,
    imageUrl: 'https://images.unsplash.com/photo-1579298245158-33e8f548f613?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_blazer_mid',
    categoryName: 'Lifestyle',
    colors: '#FFFFFF,#000000,#E5A93C',
    sizes: 'US 6,US 7,US 8,US 9,US 10,US 11',
    description: 'In the \'70s, Nike was the new shoe on the block. So new in fact, we were still breaking into the basketball scene and testing prototypes on the feet of our local team. Of course, the design improved over the years, but the name stuck.',
    gallery: [
      'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Metcon 9',
    brand: 'Nike',
    price: 150.00,
    rating: 4.6,
    reviews: 320,
    imageUrl: 'https://images.unsplash.com/photo-1539185441755-769473a23570?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_metcon_9',
    categoryName: 'Training',
    colors: '#000000,#FF0055,#FFFFFF',
    sizes: 'US 8,US 9,US 10,US 11,US 12',
    description: 'Whatever your "why" is for working out, the Metcon 9 makes it all worth it. We improved on the 8 with a larger Hyperlift plate and added rubber rope wrap. Sworn to by some of the greatest athletes in the world.',
    gallery: [
      'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=600&auto=format&fit=crop&q=80'
    ]
  },
  {
    name: 'Nike Zoom G.T. Cut 3',
    brand: 'Nike',
    price: 190.00,
    rating: 4.7,
    reviews: 210,
    imageUrl: 'https://images.unsplash.com/photo-1606107557195-0e29a4b5b4aa?w=600&auto=format&fit=crop&q=80',
    imagePublicId: 'nike_gt_cut_3',
    categoryName: 'Basketball',
    colors: '#FF00FF,#FFFFFF,#000000',
    sizes: 'US 8,US 9,US 10,US 11,US 12',
    description: 'Create space, stop on a dime, and blow past your defender in the Air Zoom G.T. Cut 3. Designed to help you create separation, this shoe features ultra-responsive ZoomX foam for lightning-fast cuts.',
    gallery: [
      'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=600&auto=format&fit=crop&q=80'
    ]
  }
];

async function seed() {
  try {
    await db.sequelize.authenticate();
    console.log('Connected to database.');

    // 1. Delete existing data to prevent duplicates (cascade deletes images, carts, wishlists)
    console.log('Wiping existing products and categories tables...');
    await db.ProductImage.destroy({ where: {} });
    await db.Product.destroy({ where: {} });
    await db.Category.destroy({ where: {} });

    // 2. Create Categories
    console.log('Seeding categories...');
    const createdCategories = {};
    for (const cat of categoriesData) {
      const category = await db.Category.create(cat);
      createdCategories[category.name] = category.id;
    }
    console.log('Categories seeded:', Object.keys(createdCategories));

    // 3. Create Products and Gallery Images
    console.log('Seeding products...');
    for (const prod of productsData) {
      const categoryId = createdCategories[prod.categoryName];
      if (!categoryId) {
        console.warn(`Category ${prod.categoryName} not found for product ${prod.name}`);
        continue;
      }

      const product = await db.Product.create({
        name: prod.name,
        brand: prod.brand,
        price: prod.price,
        rating: prod.rating,
        reviews: prod.reviews,
        imageUrl: prod.imageUrl,
        imagePublicId: prod.imagePublicId,
        categoryId: categoryId,
        colors: prod.colors,
        sizes: prod.sizes,
        description: prod.description
      });

      console.log(`Created product: ${product.name} (ID: ${product.id})`);

      // Add gallery images
      if (prod.gallery && prod.gallery.length > 0) {
        for (let i = 0; i < prod.gallery.length; i++) {
          await db.ProductImage.create({
            productId: product.id,
            imageUrl: prod.gallery[i],
            imagePublicId: `${prod.imagePublicId}_gallery_${i}`
          });
        }
        console.log(`  Added ${prod.gallery.length} gallery images.`);
      }
    }

    console.log('✅ DATABASE SEEDING COMPLETED SUCCESSFULLY!');
    process.exit(0);
  } catch (error) {
    console.error('❌ Database seeding failed:', error);
    process.exit(1);
  }
}

seed();
