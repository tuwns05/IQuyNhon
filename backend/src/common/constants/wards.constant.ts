export const QUY_NHON_WARDS = [
  'Quy Nhơn',
  'Quy Nhơn Đông',
  'Quy Nhơn Tây',
  'Quy Nhơn Nam',
  'Quy Nhơn Bắc',
  'Nhơn Châu',
] as const;

export type QuyNhonWard = (typeof QUY_NHON_WARDS)[number];
