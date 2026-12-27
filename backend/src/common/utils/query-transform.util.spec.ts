import { parseOptionalBoolean } from './query-transform.util.js';

describe('parseOptionalBoolean', () => {
  it('parses true and false string values accurately', () => {
    expect(parseOptionalBoolean('true')).toBe(true);
    expect(parseOptionalBoolean('TRUE')).toBe(true);
    expect(parseOptionalBoolean('1')).toBe(true);
    expect(parseOptionalBoolean('false')).toBe(false);
    expect(parseOptionalBoolean('FALSE')).toBe(false);
    expect(parseOptionalBoolean('0')).toBe(false);
  });

  it('returns undefined for empty or missing values', () => {
    expect(parseOptionalBoolean(undefined)).toBeUndefined();
    expect(parseOptionalBoolean('')).toBeUndefined();
    expect(parseOptionalBoolean(null)).toBeUndefined();
  });

  it('passes invalid values through so @IsBoolean rejects them', () => {
    expect(parseOptionalBoolean('maybe')).toBe('maybe');
  });
});
