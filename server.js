
const express = require("express");

const app = express();
app.use(express.json());

const PORT = process.env.PORT || 3000;
const DISCORD_WEBHOOK = process.env.DISCORD_WEBHOOK;
const API_TOKEN = process.env.API_TOKEN;

app.get("/", (req, res) => {
    res.send("WorldFarm Webhook online!");
});

app.post("/notify", async (req, res) => {
    if (!API_TOKEN || req.headers.authorization !== `Bearer ${API_TOKEN}`) {
        return res.status(401).json({ error: "Não autorizado" });
    }

    const { event, player, item } = req.body;

    if (!["chest", "storage"].includes(event)) {
        return res.status(400).json({ error: "Evento inválido" });
    }

    if (typeof player !== "string" || typeof item !== "string") {
        return res.status(400).json({ error: "Dados inválidos" });
    }

    if (!DISCORD_WEBHOOK) {
        return res.status(500).json({ error: "Webhook não configurado" });
    }

    const title = event === "chest" ? "Baú coletado!" : "Item armazenado!";

    try {
        const response = await fetch(DISCORD_WEBHOOK, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                username: "WorldFarm",
                embeds: [{
                    title,
                    description: `Jogador: **${player}**\nItem: **${item}**`,
                    color: 5763719
                }]
            })
        });

        if (!response.ok) {
            return res.status(502).json({ error: "Discord recusou a mensagem" });
        }

        res.json({ success: true });
    } catch (error) {
        res.status(500).json({ error: "Falha ao enviar notificação" });
    }
});

app.listen(PORT, "0.0.0.0", () => {
    console.log(`Servidor iniciado na porta ${PORT}`);
});
