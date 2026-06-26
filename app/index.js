const express = require("express");
const app = express();
const port = process.env.PORT || 8080;

app.get("/", (req, res) => {
  res.status(200).send("Hola, contenedor en Cloud Run funcionando correctamente.");
});

app.get("/health", (req, res) => {
  res.status(200).json({ status: "ok" });
});

app.listen(port, () => {
  console.log(`Servidor escuchando en el puerto ${port}`);
});