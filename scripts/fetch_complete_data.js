const fs = require('fs');
const path = require('path');

// ==========================================
// CONFIGURATION
// ==========================================
const API_KEY = "1608|8SCpWWlSWVN08wlYh8hHfnBSdpsudNDCbodpBp9N14a7b653"; // User's Key
const BASE_URL = "https://csgoskins.gg/api/v1";

// Roblox doesn't support external HTTP images directly on ImageLabels without uploading them first.
// We will store the URL, but the user might need a proxy or manual upload.
// For this sim, we'll try to map rarities to colors/names effectively.

// ==========================================
// HELPERS
// ==========================================
async function apiCall(endpoint, params = {}) {
    const url = new URL(`${BASE_URL}${endpoint}`);
    Object.keys(params).forEach(key => url.searchParams.append(key, params[key]));

    console.log(`[API] Fetching ${url.toString()}...`);
    try {
        const response = await fetch(url, {
            headers: {
                "Authorization": `Bearer ${API_KEY}`,
                "Content-Type": "application/json"
            }
        });

        if (!response.ok) {
            if (response.status === 402) {
                console.warn("⚠️  Payment Required: Your API key works, but you need a subscription to access this endpoint.");
                console.warn("⚠️  Falling back to MOCK DATA for demonstration purposes.");
                return "MOCK_MODE";
            }
            throw new Error(`HTTP ${response.status}: ${await response.text()}`);
        }

        return await response.json();
    } catch (err) {
        console.error(`❌ API Request Failed: ${err.message}`);
        return null;
    }
}

// ==========================================
// MAIN LOGIC
// ==========================================
async function main() {
    console.log("🚀 Starting CS:GO Data Fetcher...");
    
    // 1. Fetch Prices
    let pricesMap = new Map();
    const pricesData = await apiCall('/prices');
    
    if (pricesData === "MOCK_MODE") {
        return generateMockData();
    }

    if (Array.isArray(pricesData)) {
        pricesData.forEach(item => {
            // item structure: { market_hash_name: "...", price: { min: 123, ... } }
            if (item.market_hash_name && item.price) {
                pricesMap.set(item.market_hash_name, item.price.min || item.price.avg || 0);
            }
        });
        console.log(`✅ Loaded ${pricesMap.size} prices.`);
    }

    // 2. Fetch Details (Paginated)
    // We'll limit to 5 pages for this demo to avoid hitting rate limits or taking forever
    // Real usage: loop until response is empty
    let items = [];
    const MAX_PAGES = 5; 
    
    for (let page = 1; page <= MAX_PAGES; page++) {
        const details = await apiCall('/advanced-item-details', { page: page, limit: 50 });
        if (!details || !Array.isArray(details) || details.length === 0) break;
        
        items.push(...details);
        console.log(`   Fetched page ${page} (${details.length} items)`);
    }
    
    console.log(`✅ Total items fetched: ${items.length}`);

    // 3. Process & Group
    const groupedCases = {};

    items.forEach(item => {
        // Find price
        const price = pricesMap.get(item.market_hash_name) || 0;
        
        // Skip items without price or very cheap ones (optional filter)
        if (price < 0.10) return;

        // Determine Collection/Case
        // API 'advanced-item-details' usually has a 'collection' or 'crates' field
        // If not, we'll group by 'Rarity' or just 'All'
        // Let's assume item.collection is the name, or item.crates is an array of cases it's in.
        
        let caseName = "Global Case";
        if (item.crates && item.crates.length > 0) {
            caseName = item.crates[0].name; // Use the first case it's found in
        } else if (item.collection) {
            caseName = item.collection.name;
        }

        if (!groupedCases[caseName]) {
            groupedCases[caseName] = {
                Price: 2.50, // Standard key price approx
                Image: "", // Case image if available
                Items: []
            };
        }

        groupedCases[caseName].Items.push({
            Name: item.market_hash_name,
            Rarity: item.rarity ? item.rarity.name : "Mil-Spec", // Adjust based on actual API field
            Price: price,
            Image: item.image_url || "",
            Chance: 0 // Will calculate later
        });
    });

    generateLuau(groupedCases);
}

// ==========================================
// MOCK DATA GENERATOR (Fallback)
// ==========================================
function generateMockData() {
    console.log("🛠️  Generating extensive mock data...");
    
    const mockCases = {
        "Revolution Case": {
            Price: 5.00,
            Image: "rbxassetid://123456789", 
            Items: [
                { Name = "AK-47 | Head Shot", Rarity = "Covert", Price = 150.00, Image = "https://example.com/ak.png" },
                { Name = "M4A4 | Temukau", Rarity = "Covert", Price = 120.00, Image = "https://example.com/m4.png" },
                { Name = "AWP | Duality", Rarity = "Classified", Price = 25.00, Image = "https://example.com/awp.png" },
                { Name = "P2000 | Wicked Sick", Rarity = "Classified", Price = 15.00, Image = "" },
                { Name = "Glock-18 | Umbral Rabbit", Rarity = "Restricted", Price = 5.00, Image = "" },
            ]
        },
        "Recoil Case": {
            Price: 2.50,
            Image: "",
            Items: [
                { Name = "USP-S | Printstream", Rarity = "Covert", Price = 80.00, Image = "" },
                { Name = "AK-47 | Ice Coaled", Rarity = "Classified", Price = 12.00, Image = "" },
                { Name = "P250 | Visions", Rarity = "Restricted", Price = 4.00, Image = "" },
            ]
        },
        "Chroma 3 Case": {
            Price: 1.20,
            Image: "",
            Items: [
                { Name = "PP-Bizon | Judgement of Anubis", Rarity = "Covert", Price = 12.00, Image = "" },
                { Name = "M4A1-S | Chantico's Fire", Rarity = "Covert", Price = 90.00, Image = "" },
                { Name = "P250 | Asiimov", Rarity = "Classified", Price = 15.00, Image = "" },
            ]
        }
    };

    // Add chances
    Object.values(mockCases).forEach(c => {
        c.Items.forEach(i => {
            if(i.Rarity === "Covert") i.Chance = 0.0064;
            else if(i.Rarity === "Classified") i.Chance = 0.032;
            else if(i.Rarity === "Restricted") i.Chance = 0.1598;
            else i.Chance = 0.79;
        });
    });

    generateLuau(mockCases);
}

// ==========================================
// LUAU GENERATOR
// ==========================================
function generateLuau(casesData) {
    let content = `local CaseData = {}\n\n`;
    content += `CaseData.Cases = {\n`;

    for (const [caseName, caseData] of Object.entries(casesData)) {
        // Sort items by price desc
        caseData.Items.sort((a, b) => b.Price - a.Price);

        content += `    ["${caseName}"] = {\n`;
        content += `        Price = ${caseData.Price},\n`;
        content += `        Image = "${caseData.Image}",\n`;
        content += `        Items = {\n`;

        caseData.Items.forEach(item => {
            // Auto-calculate chance if not set (simple heuristic)
            let chance = item.Chance || 0;
            if (chance === 0) {
                if (item.Rarity.includes("Covert")) chance = 0.01;
                else if (item.Rarity.includes("Classified")) chance = 0.05;
                else if (item.Rarity.includes("Restricted")) chance = 0.20;
                else chance = 0.74;
            }

            // Sanitize strings
            const safeName = (item.Name || "Unknown").replace(/"/g, '\\"');
            const safeRarity = (item.Rarity || "Mil-Spec").replace(/"/g, '\\"');
            const safeImage = (item.Image || "").replace(/"/g, '\\"');

            content += `            { Name = "${safeName}", Rarity = "${safeRarity}", Price = ${item.Price}, Chance = ${chance}, Image = "${safeImage}" },\n`;
        });

        content += `        }\n`;
        content += `    },\n`;
    }

    content += `}\n\n`;
    content += `return CaseData`;

    const outputPath = path.join(__dirname, '../src/shared/CaseData.luau');
    fs.writeFileSync(outputPath, content);
    console.log(`\n✅ Generated CaseData.luau at ${outputPath}`);
    console.log(`ℹ️  Note: External images ("https://...") will NOT render in Roblox unless uploaded.`);
}

main();
