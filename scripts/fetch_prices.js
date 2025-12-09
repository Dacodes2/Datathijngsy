const fs = require('fs');
const path = require('path');

// API Key provided by user
const API_KEY = "1608|8SCpWWlSWVN08wlYh8hHfnBSdpsudNDCbodpBp9N14a7b653";
const API_URL = "https://csgoskins.gg/api/v1/prices";

async function fetchPrices() {
    console.log("Fetching prices from csgoskins.gg...");
    try {
        const response = await fetch(API_URL, {
            headers: {
                "Authorization": `Bearer ${API_KEY}`
            }
        });

        if (!response.ok) {
            const errorText = await response.text();
            throw new Error(`API Error ${response.status}: ${errorText}`);
        }

        const data = await response.json();
        console.log(`Fetched ${data.length || 0} items.`);
        return data;
    } catch (error) {
        console.error("Failed to fetch prices:", error.message);
        return null;
    }
}

function generateLuauModule(apiData) {
    if (!apiData) return;

    let content = `local CaseData = {}\n\n`;
    content += `CaseData.Cases = {\n`;
    
    // Create a "Global Case" with random high-tier items since API doesn't group by case easily
    // In a real app, you'd filter by 'collection' if available in advanced details
    content += `    ["Global Case"] = {\n`;
    content += `        Price = 10.00,\n`;
    content += `        Image = "",\n`;
    content += `        Items = {\n`;

    // Take top 50 items for the demo (or random ones)
    // The API structure for 'prices' usually returns a list of objects.
    // Assuming structure: [{ market_hash_name: "...", price: { min: 10.00, ... } }, ...]
    
    // Mocking the structure based on standard API patterns (adjust if needed)
    const items = Array.isArray(apiData) ? apiData : (apiData.items || []);
    
    let count = 0;
    for (const item of items) {
        if (count > 50) break;
        
        // Skip cheap items for this "Premium" case
        const price = item.price?.min || item.min_price || 0;
        if (price < 5) continue;

        const name = item.market_hash_name || item.name || "Unknown Item";
        
        // Simple rarity heuristic
        let rarity = "Mil-Spec";
        if (price > 100) rarity = "Covert";
        else if (price > 50) rarity = "Classified";
        else if (price > 20) rarity = "Restricted";

        content += `            { Name = "${name.replace(/"/g, '\\"')}", Rarity = "${rarity}", Price = ${price}, Chance = 0.02 },\n`;
        count++;
    }

    content += `        }\n`;
    content += `    }\n`;
    content += `}\n\n`;
    content += `return CaseData`;

    const outputPath = path.join(__dirname, '../src/shared/CaseData.luau');
    fs.writeFileSync(outputPath, content);
    console.log(`Generated CaseData.luau at ${outputPath}`);
}

// Run
fetchPrices().then(generateLuauModule);
