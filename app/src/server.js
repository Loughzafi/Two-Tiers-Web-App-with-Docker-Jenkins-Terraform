require('dotenv').config();

const app = require('./app');

const port = Number(process.env.APP_PORT || 3000);

app.listen(port, () => {
  console.log(`Web service listening on port ${port}`);
});
