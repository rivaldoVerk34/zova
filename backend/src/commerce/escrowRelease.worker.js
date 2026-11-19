import * as commerceRepo from './commerce.repository.js';

const CHECK_INTERVAL = 60 * 60 * 1000; // toutes les heures — pas besoin de la fréquence des enchères (60s)

async function releaseExpiredEscrows() {
  const holds = await commerceRepo.findExpiredEscrowHolds();
  if (holds.length === 0) return;

  let released = 0;
  for (const hold of holds) {
    const result = await commerceRepo.releaseEscrowSystem(hold.id);
    if (result.released) released++;
  }

  console.log(`💰 Escrow auto-release : ${released}/${holds.length} fonds libérés (7j sans confirmation)`);
}

export function startEscrowReleaseWorker() {
  releaseExpiredEscrows().catch(err => console.error('❌ Escrow auto-release initiale:', err));
  setInterval(() => {
    releaseExpiredEscrows().catch(err => console.error('❌ Escrow auto-release:', err));
  }, CHECK_INTERVAL);
}
