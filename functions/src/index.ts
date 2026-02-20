import { onRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { MercadoPagoConfig, Payment } from "mercadopago";
import cors from "cors";
import crypto from "crypto";

admin.initializeApp();

const client = new MercadoPagoConfig({
    accessToken: process.env.MERCADOPAGO_TOKEN as string,
});

const paymentClient = new Payment(client);

// 🔹 Middleware CORS
const corsMiddleware = cors({ origin: true });

// 🔐 Middleware de autenticação
async function verifyUser(req: any) {
    const authHeader = req.headers.authorization;
    if (!authHeader) throw new Error("Token não enviado");

    const idToken = authHeader.split("Bearer ")[1];
    const decoded = await admin.auth().verifyIdToken(idToken);
    return decoded.uid;
}

// =============================
// 🔵 PIX
// =============================
export const createPixPayment = onRequest(
    { secrets: ["MERCADOPAGO_TOKEN"] },
    async (req, res) => {
        corsMiddleware(req, res, async () => {
            try {
                const uid = await verifyUser(req);
                const { amount, email } = req.body;

                const payment = await paymentClient.create({
                    body: {
                        transaction_amount: Number(amount),
                        description: "Depósito via PIX",
                        payment_method_id: "pix",
                        payer: { email },
                    },
                });

                await admin.firestore()
                    .collection("payments")
                    .doc(payment.id!.toString())
                    .set({
                        userId: uid,
                        amount,
                        method: "pix",
                        status: "pending",
                        createdAt: admin.firestore.FieldValue.serverTimestamp(),
                    });

                res.json({
                    id: payment.id,
                    qr_code: payment.point_of_interaction?.transaction_data?.qr_code,
                    qr_code_base64: payment.point_of_interaction?.transaction_data?.qr_code_base64,
                });
            } catch (error) {
                console.error("Erro PIX:", error);
                res.status(400).json({ error: "Erro ao criar pagamento PIX" });
            }
        });
    }
);

// =============================
// 🟣 CARTÃO
// =============================
export const secureWebhook = onRequest(
    { secrets: ["MERCADOPAGO_TOKEN"] },
    async (req, res): Promise<void> => {
        try {
            console.log("Webhook recebido:", JSON.stringify(req.body, null, 2));

            // Captura a assinatura
            const signature = req.headers["x-meli-signature"] || req.headers["x-mp-signature"];
            if (!signature) {
                console.warn("Webhook sem assinatura!");
                res.sendStatus(400);
                return;
            }

            // Valida assinatura
            const rawBody = JSON.stringify(req.body);
            const hmac = crypto.createHmac("sha256", process.env.MERCADOPAGO_TOKEN!);
            hmac.update(rawBody);
            const digest = hmac.digest("hex");

            if (digest !== signature) {
                console.warn("Assinatura inválida!");
                res.sendStatus(403);
                return;
            }

            console.log("Assinatura válida. Processando...");

            // Extrai dados do pagamento
            const paymentId = req.body?.data?.id;
            const paymentStatus = req.body?.data?.status; // geralmente vem do webhook
            const payerEmail = req.body?.data?.payer?.email; // email do pagador
            const amount = req.body?.data?.transaction_amount;

            if (!paymentId) {
                console.warn("Webhook sem paymentId!");
                res.sendStatus(200);
                return;
            }

            console.log(`Pagamento: ${paymentId}, Status: ${paymentStatus}, Email: ${payerEmail}, Valor: ${amount}`);

            // Busca o documento no Firestore pelo email e valor (mais confiável para PIX real)
            const paymentsRef = admin.firestore().collection("payments");
            const querySnapshot = await paymentsRef
                .where("method", "==", "pix")
                .where("amount", "==", amount)
                .where("status", "==", "pending")
                .get();

            if (querySnapshot.empty) {
                console.warn("Nenhum pagamento pendente encontrado para atualizar!");
                res.sendStatus(200);
                return;
            }

            for (const doc of querySnapshot.docs) {
                const paymentData = doc.data() as any;
                const userId = paymentData.userId;

                if (paymentStatus === "approved") {
                    // Atualiza carteira do usuário
                    await admin.firestore().collection("users").doc(userId).update({
                        walletMain: admin.firestore.FieldValue.increment(amount),
                    });

                    // Atualiza status do pagamento
                    await doc.ref.update({ status: "approved" });

                    console.log(`Pagamento ${doc.id} aprovado e carteira atualizada!`);
                } else if (paymentStatus === "rejected") {
                    await doc.ref.update({ status: "rejected" });
                    console.log(`Pagamento ${doc.id} rejeitado.`);
                } else {
                    console.log(`Pagamento ${doc.id} em status ${paymentStatus}, nada alterado.`);
                }
            }

            res.sendStatus(200);

        } catch (error: any) {
            console.error("Erro no webhook seguro:", error);
            res.status(500).json({ error: "Erro ao processar webhook", details: error.message });
        }
    }
);


// =============================
// 🔴 REQUEST WITHDRAW
// =============================
export const requestWithdraw = onRequest(async (req, res): Promise<void> => {
    // ✅ Aplica CORS corretamente
    await new Promise<void>((resolve, reject) => {
        corsMiddleware(req, res, (err: any) => {
            if (err) reject(err);
            else resolve();
        });
    });

    try {
        const uid = await verifyUser(req);
        const { amount } = req.body;

        if (!amount || amount <= 0) {
            res.status(400).json({ error: "Valor inválido" });
            return;
        }

        const userRef = admin.firestore().collection("users").doc(uid);

        await admin.firestore().runTransaction(async (transaction) => {
            const userDoc = await transaction.get(userRef);
            if (!userDoc.exists) throw new Error("Usuário não encontrado");

            const walletMain = userDoc.data()?.walletMain || 0;
            const walletLocked = userDoc.data()?.walletLocked || 0;

            if (amount > walletMain) throw new Error("Saldo insuficiente");

            transaction.update(userRef, {
                walletMain: walletMain - amount,
                walletLocked: walletLocked + amount,
            });

            const newTransactionRef = admin.firestore().collection("transactions").doc();
            transaction.set(newTransactionRef, {
                userId: uid,
                type: "withdraw",
                amount: amount,
                status: "pending",
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });
        });

        res.status(200).json({ success: true });

    } catch (error: any) {
        console.error("Erro Withdraw:", error);
        res.status(400).json({ error: error.message });
    }
});

export const testPixStatus = onRequest(async (req, res): Promise<void> => {
    try {
        const paymentId = req.query.paymentId as string;
        if (!paymentId) {
            res.status(400).json({ error: "paymentId é obrigatório" });
            return; // <- aqui termina a função
        }

        const payment = await paymentClient.get({ id: Number(paymentId) });

        if (!payment) {
            res.status(404).json({ error: "Pagamento não encontrado no Mercado Pago" });
            return;
        }

        res.json({ status: payment.status, payment }); // <- apenas chama, não retorna
    } catch (error: any) {
        console.error("Erro ao verificar status PIX:", error);
        res.status(500).json({ error: "Erro ao verificar status PIX", details: error.message });
    }
});

// 🔹 Função de teste PIX para navegador
export const createPixTest = onRequest(
    { secrets: ["MERCADOPAGO_TOKEN"] },
    async (req, res): Promise<void> => {
        try {
            const amount = 2; // valor do PIX
            const email = "teste@teste.com"; // email do pagador (qualquer email válido)

            // Criar pagamento PIX no Mercado Pago
            const payment = await paymentClient.create({
                body: {
                    transaction_amount: amount,
                    description: "PIX de teste",
                    payment_method_id: "pix",
                    payer: { email },
                },
            });

            // Salvar no Firestore só para teste
            await admin.firestore()
                .collection("payments")
                .doc(payment.id!.toString())
                .set({
                    userId: "teste_user", // só para teste
                    amount,
                    method: "pix",
                    status: "pending",
                    createdAt: admin.firestore.FieldValue.serverTimestamp(),
                });

            // Retornar QR code e ID do pagamento
            res.json({
                paymentId: payment.id,
                qr_code: payment.point_of_interaction?.transaction_data?.qr_code,
                qr_code_base64: payment.point_of_interaction?.transaction_data?.qr_code_base64,
            });
        } catch (error: any) {
            console.error("Erro criar PIX de teste:", error.response || error);
            res.status(500).json({ error: error.message || "Erro ao criar PIX de teste" });
        }
    }
);

// =============================
// 🔹 Função de teste PIX aprovada
// =============================
export const simulatePixApproval = onRequest(
    { secrets: ["MERCADOPAGO_TOKEN"] },
    async (req, res): Promise<void> => {
        try {
            // Simulando pagamento aprovado
            const fakePayment = {
                data: {
                    id: "1234567890", // ID de teste
                    status: "approved",
                    transaction_amount: 42, // valor de teste
                    payer: { email: "teste@teste.com" },
                },
            };

            const paymentId = fakePayment.data.id;
            const amount = fakePayment.data.transaction_amount;

            // Atualiza Firestore como se fosse webhook real
            const paymentDocRef = admin.firestore().collection("payments").doc(paymentId);
            const paymentDoc = await paymentDocRef.get();

            // Se não existir, cria um registro de teste
            if (!paymentDoc.exists) {
                await paymentDocRef.set({
                    userId: "teste_user",
                    amount,
                    method: "pix",
                    status: "pending",
                    createdAt: admin.firestore.FieldValue.serverTimestamp(),
                });
            }

            // Atualiza para aprovado
            await paymentDocRef.update({
                status: "approved",
            });

            // Atualiza a wallet do usuário
            const userRef = admin.firestore().collection("users").doc("teste_user");
            await userRef.set(
                { walletMain: admin.firestore.FieldValue.increment(amount) },
                { merge: true }
            );

            res.json({
                message: "PIX simulado como aprovado!",
                paymentId,
                status: fakePayment.data.status,
                amount,
            });
        } catch (error: any) {
            console.error("Erro ao simular PIX:", error);
            res.status(500).json({ error: error.message || "Erro desconhecido" });
        }
    }
);



