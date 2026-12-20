
const express = require("express");

const app = express();
app.use(express.json({ limit: "10kb" }));

const PORT = process.env.PORT || 3000;
const API_TOKEN = process.env.API_TOKEN;

// Valida se o endereço é realmente um webhook do Discord.
function validarWebhook(url) {
    try {
        const parsed = new URL(url);

        return (
            parsed.protocol === "https:" &&
            ["discord.com", "discordapp.com"].includes(parsed.hostname) &&
            /^\/api\/webhooks\/\d+\/[^/]+\/?$/.test(parsed.pathname)
        );
    } catch {
        return false;
    }
}

// Autenticação da API.
function autenticar(req, res, next) {
    if (!API_TOKEN ||
        req.headers.authorization !== `Bearer ${API_TOKEN}`) {
        return res.status(401).json({
            success: false,
            message: "Acesso não autorizado."
        });
    }

    next();
}

// Página inicial.
app.get("/", (req, res) => {
    res.send("WorldFarm Webhook está online!");
});

// Testar webhook individual.
app.post("/test", autenticar, async (req, res) => {
    const { webhook } = req.body;

    if (!validarWebhook(webhook)) {
        return res.status(400).json({
            success: false,
            message: "URL de webhook inválida."
        });
    }

    try {
        const response = await fetch(webhook, {
            method: "POST",
            headers: {
                "Content-Type": "application/json"
            },
            body: JSON.stringify({
                username: "WorldFarm",
                content: "Webhook conectado com sucesso!"
            })
        });

        if (!response.ok) {
            return res.status(502).json({
                success: false,
                message: "O Discord recusou a mensagem."
            });
        }

        res.json({ success: true });
    } catch {
        res.status(500).json({
            success: false,
            message: "Erro ao conectar ao Discord."
        });
    }
});

// Enviar notificação individual.
app.post("/notify", autenticar, async (req, res) => {
    const { webhook, event, player, item } = req.body;

    if (!validarWebhook(webhook)) {
        return res.status(400).json({
            success: false,
            message: "Webhook inválido."
        });
    }

    if (!["chest", "storage"].includes(event)) {
        return res.status(400).json({
            success: false,
            message: "Evento inválido."
        });
    }

    if (
        typeof player !== "string" ||
        typeof item !== "string" ||
        player.length > 50 ||
        item.length > 100
    ) {
        return res.status(400).json({
            success: false,
            message: "Dados inválidos."
        });
    }

    const title = event === "chest"
        ? "Baú coletado!"
        : "Item armazenado!";

    try {
        const response = await fetch(webhook, {
            method: "POST",
            headers: {
                "Content-Type": "application/json"
            },
            body: JSON.stringify({
                username: "WorldFarm",
                embeds: [{
                    title: title,
                    description:
                        `Jogador: **${player}**\n` +
                        `Item: **${item}**`,
                    color: 5763719
                }]
            })
        });

        if (!response.ok) {
            return res.status(502).json({
                success: false,
                message: "Erro ao enviar para o Discord."
            });
        }

        res.json({ success: true });
    } catch {
        res.status(500).json({
            success: false,
            message: "Falha no envio."
        });
    }
});

app.listen(PORT, "0.0.0.0", () => {
    console.log("WorldFarm Webhook iniciado!");
});
