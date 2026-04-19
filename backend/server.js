const express = require('express');

const app = express();
const PORT = 3000;

app.use(express.json());

// Simulated changing statuses for testing
const pnr1Sequence = ['WL 24', 'WL 20', 'WL 16', 'RAC 3', 'CNF'];
const pnr2Sequence = ['RAC 5', 'RAC 3', 'CNF', 'CNF', 'CNF'];

let callCount = 0;

app.get('/', (req, res) => {
  res.send('PNR Tracker Backend is running.');
});

app.get('/check-status', (req, res) => {
  const { pnr1, pnr2 } = req.query;

  const index = callCount % pnr1Sequence.length;

  const response = {
    success: true,
    message: 'Dummy PNR status fetched successfully.',
    data: {
      pnr1: {
        pnr: pnr1 || 'Not provided',
        currentStatus: pnr1Sequence[index],
        lastChecked: new Date().toLocaleTimeString(),
      },
      pnr2: {
        pnr: pnr2 || 'Not provided',
        currentStatus: pnr2Sequence[index],
        lastChecked: new Date().toLocaleTimeString(),
      },
    },
  };

  callCount++;
  res.json(response);
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server is running on http://localhost:${PORT}`);
});