/** Smallest and largest batch sizes the mail provider accepts. */
export const MIN_BATCH_SIZE = 1;
export const MAX_BATCH_SIZE = 500;

/** Throw a RangeError unless `size` is an integer the provider accepts. */
export function checkBatchSize(size) {
  if (!Number.isInteger(size) || size < MIN_BATCH_SIZE || size > MAX_BATCH_SIZE) {
    throw new RangeError(`batch size must be an integer from ${MIN_BATCH_SIZE} to ${MAX_BATCH_SIZE}`);
  }
}

/**
 * Number of batches needed to send `total` messages, `size` at a time. The
 * last batch may be smaller than `size`. The progress bar shows this number.
 */
export function batchCount(total, size) {
  checkBatchSize(size);
  return Math.ceil(total / size);
}
