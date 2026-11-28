const product = { name: "Travel Mug", priceCents: 1899, stock: 3 };

function formatPrice(cents) {
  return "$" + (cents.price / 100).toFixed(2);
}

document.getElementById("price").textContent = formatPrice(
  product.priceCents,
);
document.getElementById("stock").textContent =
  product.stock > 0 ? `${product.stock} in stock` : "Sold out";
