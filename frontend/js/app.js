const API_URL = "http://localhost:5000/api";
const cartKey = "ksk-cart";

function getCart(){return JSON.parse(localStorage.getItem(cartKey)||"[]")}
function saveCart(cart){localStorage.setItem(cartKey,JSON.stringify(cart));updateCartCount()}
function updateCartCount(){const el=document.getElementById("cartCount");if(el)el.textContent=getCart().reduce((n,i)=>n+i.quantity,0)}
function addToCart(product){
  const cart=getCart();const item=cart.find(i=>i.product_id===product.id);
  item?item.quantity++:cart.push({product_id:product.id,name:product.name,price:Number(product.sale_price||product.retail_price),quantity:1});
  saveCart(cart);
}
async function fetchJson(path,fallback=[]){
  try{const r=await fetch(API_URL+path);if(!r.ok)throw new Error("API unavailable");const j=await r.json();return j.data||fallback}catch(e){return fallback}
}
function formatPKR(value){return "Rs. "+Number(value||0).toLocaleString("en-PK")}

document.addEventListener("DOMContentLoaded",async()=>{
  updateCartCount();
  const menu=document.getElementById("menuBtn"),nav=document.getElementById("mainNav");
  menu?.addEventListener("click",()=>nav.classList.toggle("open"));
  const search=document.getElementById("searchBtn"),overlay=document.getElementById("searchOverlay");
  search?.addEventListener("click",()=>overlay.classList.add("open"));
  document.getElementById("closeSearch")?.addEventListener("click",()=>overlay.classList.remove("open"));
  document.getElementById("newsletterForm")?.addEventListener("submit",e=>{e.preventDefault();alert("Thank you for subscribing.");e.currentTarget.reset()});

  const categoryGrid=document.getElementById("categoryGrid");
  if(categoryGrid){
    const fallback=["Bathroom","Kitchen","Sanitary Ware","Plumbing","Tiles"];
    const categories=await fetchJson("/catalog/categories",[]);
    (categories.length?categories.filter(c=>!c.parent_id):fallback.map((n,i)=>({name:n,slug:n.toLowerCase().replaceAll(" ","-"),id:i+1}))).slice(0,5).forEach(c=>{
      const a=document.createElement("a");a.className="category-card";a.href=`shop.html?category=${c.slug||c.id}`;
      a.innerHTML=`<div class="category-icon"></div><strong>${c.name}</strong><span>Explore collection</span>`;categoryGrid.appendChild(a);
    });
  }
  const productGrid=document.getElementById("featuredProducts");
  if(productGrid){
    const fallback=[
      {id:1,name:"KSK Wall Mounted Basin Mixer",brand_name:"KSK Premium",retail_price:12850,sale_price:11250},
      {id:2,name:"Grohe Rain Shower Set",brand_name:"Grohe",retail_price:24500,sale_price:21900},
      {id:3,name:"Master Ceramic Counter Basin",brand_name:"Master Sanitary",retail_price:18500,sale_price:null},
      {id:4,name:"Faisal One-Piece Toilet",brand_name:"Faisal",retail_price:42000,sale_price:38900}
    ];
    const products=await fetchJson("/catalog/products?featured=true",fallback);
    (products.length?products:fallback).slice(0,4).forEach(p=>{
      const card=document.createElement("article");card.className="product-card";
      card.innerHTML=`<div class="product-image">${p.sale_price?'<span class="badge">Sale</span>':""}</div><div class="product-info">
        <span class="brand-name">${p.brand_name||"KSK Sanitary"}</span><h3>${p.name}</h3>
        <div class="price-row"><strong>${formatPKR(p.sale_price||p.retail_price)}</strong>${p.sale_price?`<del>${formatPKR(p.retail_price)}</del>`:""}</div>
        <button class="add-cart">Add to Cart</button></div>`;
      card.querySelector(".add-cart").addEventListener("click",()=>addToCart(p));
      productGrid.appendChild(card);
    });
  }
});
