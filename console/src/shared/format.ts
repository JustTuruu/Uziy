// Numbers and calendar days as every area of the console writes them.

export function formatTugrik(amount: number): string {
  return new Intl.NumberFormat("mn-MN").format(Math.round(amount)) + " ₮";
}

export function formatNumber(n: number): string {
  return new Intl.NumberFormat("mn-MN").format(n);
}

/** A calendar day as the API sends it ("2027-01-31"), printed "2027.01.31". No Date: a day has no time zone. */
export function formatDay(isoDay: string): string {
  return isoDay.replaceAll("-", ".");
}

/**
 * The local calendar day of a moment, "2026.12.26". Built by hand: a browser without Mongolian locale data prints
 * toLocaleDateString("mn-MN") the American way, "12/26/2026".
 */
export function formatDate(moment: string | Date): string {
  const d = new Date(moment);
  const two = (n: number) => String(n).padStart(2, "0");
  return `${d.getFullYear()}.${two(d.getMonth() + 1)}.${two(d.getDate())}`;
}
