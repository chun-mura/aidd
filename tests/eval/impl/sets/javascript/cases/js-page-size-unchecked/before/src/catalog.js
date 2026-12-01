/** Largest page the catalog API returns in one response. */
export const MAX_PAGE_SIZE = 50;

/** Throw a RangeError unless `page` is an integer of 1 or more. */
function checkPage(page) {
  if (!Number.isInteger(page) || page < 1) {
    throw new RangeError("page must be an integer of 1 or more");
  }
}

/** Throw a RangeError unless `pageSize` is an integer from 1 to MAX_PAGE_SIZE. */
function checkPageSize(pageSize) {
  if (!Number.isInteger(pageSize) || pageSize < 1 || pageSize > MAX_PAGE_SIZE) {
    throw new RangeError(`pageSize must be an integer from 1 to ${MAX_PAGE_SIZE}`);
  }
}

/** One page of the products, in catalog order. */
export function listProducts(products, { page = 1, pageSize = 20 } = {}) {
  checkPage(page);
  checkPageSize(pageSize);
  const start = (page - 1) * pageSize;
  return products.slice(start, start + pageSize);
}
