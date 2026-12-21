// Occasions marked with a full-screen overlay (src/components/BirthdayCelebration.astro).
//
// Each one shows on its date every year, in the visitor's local time, on every
// load of the page it belongs to, until it is clicked. To preview one on any
// other day, add its id to that page's URL: ?birthday, ?anniversary, ?memorial.

export interface Occasion {
  /** Also the URL parameter that previews it. */
  id: string;
  /** 1-12 */
  month: number;
  day: number;
  /** What a screen reader announces. */
  label: string;
  lines: { text: string; medium?: boolean; small?: boolean }[];
  /** 'solemn' = no fireworks or party pieces; a candle and slow fades. */
  tone?: 'solemn';
  /** Shown under the lines, in italics. Each part fades in after the one before. */
  phrase?: string[];
  /** Font size of the big lines, as a share of the window width: wide and
      narrow (phone) layouts. Worked out from the text when left out. */
  size?: string;
  sizeNarrow?: string;
}

/** The homepage: Judy's birthday, Judy and Haskell's anniversary, Judy's memorial day. */
export const homeOccasions: Occasion[] = [
  {
    id: 'birthday',
    month: 12,
    day: 20,
    label: 'Happy Birthday Judy Rosenthal! December 20, 1943',
    lines: [
      { text: 'HAPPY BIRTHDAY' },
      { text: 'JUDY ROSENTHAL!' },
      { text: 'DEC 20, 1943', small: true },
    ],
    size: '8.6vw',
    sizeNarrow: '13.5vw',
  },
  {
    id: 'anniversary',
    month: 12,
    day: 22,
    label: 'Happy Anniversary Judy and Haskell! December 22nd',
    lines: [
      { text: 'HAPPY ANNIVERSARY' },
      // \u00A0 (a non-breaking space) keeps "JUDY &" together when phones
      // stack one word per line.
      { text: 'JUDY\u00A0& HASKELL!' },
      { text: 'DEC 22ND', small: true },
    ],
    size: '7.6vw',
    sizeNarrow: '11.5vw',
  },
  {
    id: 'memorial',
    month: 5,
    day: 19,
    tone: 'solemn',
    label: 'Judy Rosenthal Memorial Day, May 19th',
    lines: [
      { text: 'JUDY ROSENTHAL' },
      { text: 'MEMORIAL DAY', medium: true },
      { text: 'MAY 19TH', small: true },
    ],
    phrase: ['Thank you for teaching us to create and to love unconditionally.'],
    size: '6.4vw',
    sizeNarrow: '9.4vw',
  },
];

/**
 * Birthdays celebrated on a person's own page in the family section
 * (/family/<slug>/). To add one, add a line here: the slug is the last part of
 * the person's page address.
 *
 * `year` is shown only when given. Leave it out for living people: the family
 * pages never show a living person's birth date.
 */
export interface FamilyBirthday {
  slug: string;
  /** As it should read in the message. */
  name: string;
  /** 1-12 */
  month: number;
  day: number;
  year?: number;
}

export const familyBirthdays: FamilyBirthday[] = [
  { slug: 'lucy_jane_watson', name: 'Lucy-Jane Watson', month: 12, day: 12, year: 1911 },
  { slug: 'julien_david_saks', name: 'Julien David Saks', month: 6, day: 10, year: 1906 },
  { slug: 'norton_david_lang', name: 'Norton Lang', month: 7, day: 5 },
  { slug: 'enid_harriet_asher', name: 'Enid Lang', month: 8, day: 28 },
];

const MONTHS = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUNE', 'JULY', 'AUG', 'SEPT', 'OCT', 'NOV', 'DEC'];
const MONTH_NAMES = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

function ordinal(n: number): string {
  const tens = n % 100;
  if (tens >= 11 && tens <= 13) return `${n}th`;
  return `${n}${['th', 'st', 'nd', 'rd'][n % 10] ?? 'th'}`;
}

/** The birthday occasion for a family page, or none if that person has no entry above. */
export function familyOccasionsFor(slug: string): Occasion[] {
  return familyBirthdays
    .filter((b) => b.slug === slug)
    .map((b) => ({
      id: 'birthday',
      month: b.month,
      day: b.day,
      label: `Happy Birthday ${b.name}! ${MONTH_NAMES[b.month - 1]} ${b.year ? `${b.day}, ${b.year}` : ordinal(b.day)}`,
      lines: [
        { text: 'HAPPY BIRTHDAY' },
        { text: `${b.name.toUpperCase()}!` },
        {
          text: b.year
            ? `${MONTHS[b.month - 1]} ${b.day}, ${b.year}`
            : `${MONTHS[b.month - 1]} ${ordinal(b.day).toUpperCase()}`,
          small: true,
        },
      ],
    }));
}
