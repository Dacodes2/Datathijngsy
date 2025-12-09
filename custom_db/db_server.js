const http = require('http');
const fs = require('fs');
const path = require('path');
const mongoose = require('mongoose');

const PORT = process.env.PORT || 3000;
const DB_FILE = path.join(__dirname, 'database.json');
const MONGODB_URI = process.env.MONGODB_URI;

// --- MONGODB SETUP ---
let PlayerModel;
if (MONGODB_URI) {
    console.log("Connecting to MongoDB...");
    mongoose.connect(MONGODB_URI)
        .then(() => console.log("✅ Connected to MongoDB"))
        .catch(err => console.error("❌ MongoDB Error:", err));

    const playerSchema = new mongoose.Schema({
        key: { type: String, required: true, unique: true },
        value: { type: Object, required: true }
    });
    PlayerModel = mongoose.model('Player', playerSchema);
}

// --- FILE DB HELPERS (Fallback) ---
if (!fs.existsSync(DB_FILE) && !MONGODB_URI) {
    fs.writeFileSync(DB_FILE, JSON.stringify({}, null, 2));
}

function readDB() {
    try {
        const data = fs.readFileSync(DB_FILE, 'utf8');
        return JSON.parse(data);
    } catch (e) {
        return {};
    }
}

function writeDB(data) {
    fs.writeFileSync(DB_FILE, JSON.stringify(data, null, 2));
}

const server = http.createServer(async (req, res) => {
    // CORS Headers
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST');
    res.setHeader('Content-Type', 'application/json');

    const url = new URL(req.url, `http://${req.headers.host}`);
    const key = url.searchParams.get('key');

    // GET /get?key=UserId
    if (req.method === 'GET' && url.pathname === '/get') {
        if (!key) {
            res.statusCode = 400;
            return res.end(JSON.stringify({ error: 'Missing key' }));
        }

        let value = null;
        try {
            if (MONGODB_URI && PlayerModel) {
                const doc = await PlayerModel.findOne({ key });
                value = doc ? doc.value : null;
            } else {
                const db = readDB();
                value = db[key] || null;
            }
        } catch (e) {
            console.error(e);
        }

        console.log(`[READ] Key: ${key} ->`, value ? 'Found' : 'Nil');
        return res.end(JSON.stringify({ success: true, data: value }));
    }

    // POST /set
    if (req.method === 'POST' && url.pathname === '/set') {
        let body = '';
        req.on('data', chunk => body += chunk.toString());
        req.on('end', async () => {
            try {
                const payload = JSON.parse(body);
                if (!payload.key || payload.value === undefined) {
                    res.statusCode = 400;
                    return res.end(JSON.stringify({ error: 'Missing key or value' }));
                }

                if (MONGODB_URI && PlayerModel) {
                    await PlayerModel.findOneAndUpdate(
                        { key: payload.key },
                        { value: payload.value },
                        { upsert: true, new: true }
                    );
                } else {
                    const db = readDB();
                    db[payload.key] = payload.value;
                    writeDB(db);
                }

                console.log(`[SAVE] Key: ${payload.key} -> Saved`);
                return res.end(JSON.stringify({ success: true }));
            } catch (e) {
                console.error(e);
                res.statusCode = 500;
                return res.end(JSON.stringify({ error: 'Server Error' }));
            }
        });
        return;
    }

    res.statusCode = 404;
    res.end(JSON.stringify({ error: 'Endpoint not found' }));
});

server.listen(PORT, () => {
    console.log(`
    🚀 CUSTOM DATASTORE RUNNING!
    ---------------------------
    Mode: ${MONGODB_URI ? 'MongoDB (Cloud)' : 'Local File (JSON)'}
    Url: http://localhost:${PORT}
    `);
});