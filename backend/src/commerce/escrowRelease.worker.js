import { findReleasableHolds, releaseSystem } from './escrowRelease.js';

const CHECK_INTERVAL = 60 * 60 * 1000; // toutes les heures — pas besoin de la fréquence des enchères (60s)

async function releaseExpiredEscrows() {
  const holds = await findReleasableHolds();
  if (holds.length === 0) return;

  let released = 0;
  for (const hold of holds) {
    const result = await releaseSystem(hold.id);
    if (result.released) released++;
  }

  console.log(`💰 Escrow auto-release : ${released}/${holds.length} fonds libérés (livraison sans litige)`);
}

export function startEscrowReleaseWorker() {
  releaseExpiredEscrows().catch(err => console.error('❌ Escrow auto-release initiale:', err));
  setInterval(() => {
    releaseExpiredEscrows().catch(err => console.error('❌ Escrow auto-release:', err));
  }, CHECK_INTERVAL);
}
